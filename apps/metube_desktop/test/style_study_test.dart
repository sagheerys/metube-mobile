import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/link/prepare_worker.dart';
import 'package:metube_desktop/data/link/style_run.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/screen/screen_data.dart';
import 'package:metube_desktop/data/screen/screen_engine.dart';
import 'package:metube_desktop/data/speech/speech_engine.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'speech_test.dart' show until;

const _url = 'https://www.youtube.com/watch?v=style1';

/// A frame of one colour, as the player would write it.
List<int> _frame(int r, int g, int b) {
  final picture = img.Image(width: 160, height: 90);
  img.fill(picture, color: img.ColorRgb8(r, g, b));
  return img.encodeJpg(picture);
}

/// Eight seconds of fingerprints, 25 a second: one scene to the fourth
/// second, another after.
StyleScan _scan() => (
  lengthMs: 8000,
  lost: 0,
  prints: [
    for (var ms = 0; ms < 8000; ms += 40)
      (ms: ms, grey: Uint8List(256)..fillRange(0, 256, ms < 4000 ? 30 : 220)),
  ],
);

/// Sound: four seconds of tone, one second of nothing, three of tone.
Future<AudioOutcome> _sound({
  required String source,
  required Map<String, String> headers,
  required File into,
  required File stop,
  Duration? expected,
}) async {
  final samples = Int16List(8 * 16000);
  for (var i = 0; i < samples.length; i++) {
    final quiet = i >= 4 * 16000 && i < 5 * 16000;
    samples[i] = quiet ? 0 : (i % 40 < 20 ? 12000 : -12000);
  }
  await into.writeAsBytes([
    ...List.filled(44, 0),
    ...samples.buffer.asUint8List(),
  ]);
  return AudioOutcome.done;
}

void main() {
  late Directory dir, data;
  late PrepareFiles files;
  late TranscriptStore transcripts;
  final id = clipIdFor(_url);

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('ember_style_');
    data = Directory('${dir.path}/data')..createSync();
    files = PrepareFiles(data);
    transcripts = TranscriptStore(Directory('${data.path}/transcripts'));
    await transcripts.write(
      Transcript(
        canonicalUrl: _url,
        language: 'en',
        source: Transcript.captions,
        fetchedAt: DateTime.utc(2026, 11, 27),
        segments: [
          TranscriptSegment(
            start: Duration.zero,
            end: const Duration(seconds: 2),
            text: 'one two three four',
            words: const [
              TranscriptWord(Duration.zero, 'one'),
              TranscriptWord(Duration(milliseconds: 500), 'two'),
            ],
          ),
        ],
      ),
    );
  });
  tearDown(() async {
    for (var tries = 0; ; tries++) {
      try {
        dir.deleteSync(recursive: true);
        return;
      } on FileSystemException {
        if (tries >= 20) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  ({ProviderContainer c, List<String> calls}) make({
    bool picture = true,
    Future<void>? loaded,
  }) {
    final calls = <String>[];
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        libraryItemsProvider.overrideWith(
          (ref) async => [
            if (loaded != null) ...await loaded.then((_) => const []),
            LibraryItem(
              canonicalUrl: _url,
              title: 'Five habits',
              onServer: false,
              localPath: (File(
                '${dir.path}/a.mp4',
              )..writeAsStringSync('x')).path,
            ),
          ],
        ),
        playlistsProvider.overrideWith((ref) async => const []),
        transcriptStoreProvider.overrideWithValue(transcripts),
        screenStoreProvider.overrideWithValue(
          ScreenTextStore(Directory('${data.path}/screen')),
        ),
        apiClientProvider.overrideWithValue(null),
        linkDataFolderProvider.overrideWithValue(data),
        initialLinkSettingsProvider.overrideWithValue(
          const LinkSettings(on: true, whole: true, prepare: true),
        ),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${dir.path}/log.txt'),
        ),
        audioExtractorProvider.overrideWithValue(_sound),
        frameTakerProvider.overrideWithValue(({
          required source,
          required headers,
          required into,
          required stop,
          spacing = FrameSpacing.screen,
          onProgress,
        }) async {
          calls.add('frames');
          if (!picture) return FrameOutcome.noPicture;
          await into.create(recursive: true);
          for (final (i, rgb) in [(30, 26, 23), (244, 239, 230)].indexed) {
            File('${into.path}/${'${i * 3000}'.padLeft(9, '0')}.jpg')
                .writeAsBytesSync(_frame(rgb.$1, rgb.$2, rgb.$3));
          }
          return FrameOutcome.done;
        }),
        styleScannerProvider.overrideWithValue(({
          required source,
          required headers,
          required stop,
          onProgress,
        }) async {
          calls.add('scan');
          return _scan();
        }),
        momentTakerProvider.overrideWithValue(({
          required source,
          required headers,
          required moments,
          required into,
          required stop,
        }) async {
          calls.add('moments');
          await into.create(recursive: true);
          for (final ms in moments) {
            File('${into.path}/${'$ms'.padLeft(9, '0')}.jpg')
                .writeAsBytesSync(_frame(200, 90, 40));
          }
          return moments.length;
        }),
      ],
    );
    addTearDown(c.dispose);
    c.listen(linkSnapshotWriterProvider, (_, _) {});
    c.listen(prepareWorkerProvider, (_, _) {});
    return (c: c, calls: calls);
  }

  // Studying a clip reads pictures and sound, seconds of work that take
  // far longer while other suites run beside it.
  Future<PrepareStatus> ready(ProviderContainer c) async {
    await until(() {
      final s = c.read(prepareWorkerProvider)[id];
      return s?.state == PrepareState.ready || s?.state == PrepareState.failed;
    }, within: const Duration(seconds: 30));
    return c.read(prepareWorkerProvider)[id]!;
  }

  test('**the guard**: a clip asked for its style leaves a card and its '
      'bursts beside its frames', () async {
    final run = make();
    await run.c.read(linkEntriesProvider.future);
    await files.request(id, DateTime.now().toUtc(), style: true);
    final status = await ready(run.c);
    expect(status.style, PreparePart.done);
    final card = (await files.readStyle(id))!;
    expect(card.lengthMs, 8000);
    expect(card.changes, hasLength(1));
    expect((card.changes.single - 4000).abs(), lessThanOrEqualTo(450));
    expect(card.bursts, hasLength(2));
    for (var i = 0; i < card.bursts.length; i++) {
      expect(files.burstOf(id, i).existsSync(), isTrue);
    }
    expect(card.words!.perSecond, 2.0);
    expect(card.words!.perWord, isTrue);
    expect(card.speechPercent, 25);
    expect(card.silencePercent, 13);
    expect(card.colours, isNotEmpty);
    // The raw frames taken for the bursts and the sound read are gone.
    expect(
      Directory('${files.folderOf(id).path}/burstraw').existsSync(),
      isFalse,
    );
    expect(File('${files.folderOf(id).path}/style.wav').existsSync(), isFalse);
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('**the guard**: a clip already prepared is studied without taking '
      'its frames again', () async {
    final run = make();
    await run.c.read(linkEntriesProvider.future);
    await files.request(id, DateTime.now().toUtc());
    final first = await ready(run.c);
    expect(first.style, isNull);
    expect(run.calls, ['frames']);

    await files.request(
      id,
      DateTime.now().toUtc().add(const Duration(seconds: 1)),
      style: true,
    );
    await until(() => run.c.read(prepareWorkerProvider)[id]?.style != null);
    final again = run.c.read(prepareWorkerProvider)[id]!;
    expect(again.style, PreparePart.done);
    expect(again.frames, first.frames);
    expect(run.calls, ['frames', 'scan', 'moments']);
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('**the guard**: a request waiting when Ember opens is answered once '
      'the library is loaded, not dropped as outside the scope', () async {
    // The companion opens Ember for a request it wrote while Ember was
    // closed: the request is there before the library is.
    await files.request(id, DateTime.now().toUtc(), style: true);
    final library = Completer<void>();
    final run = make(loaded: library.future);
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(files.requestOf(id).existsSync(), isTrue);
    expect(run.c.read(prepareWorkerProvider), isEmpty);
    library.complete();
    final status = await ready(run.c);
    expect(status.state, PrepareState.ready);
    expect(status.style, PreparePart.done);
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('without study_style nothing is measured', () async {
    final run = make();
    await run.c.read(linkEntriesProvider.future);
    await files.request(id, DateTime.now().toUtc());
    final status = await ready(run.c);
    expect(status.style, isNull);
    expect(run.calls, ['frames']);
    expect(files.styleOf(id).existsSync(), isFalse);
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('a clip with no picture has no card, and is not scanned', () async {
    final run = make(picture: false);
    await run.c.read(linkEntriesProvider.future);
    await files.request(id, DateTime.now().toUtc(), style: true);
    final status = await ready(run.c);
    expect(status.style, PreparePart.none);
    expect(run.calls, ['frames']);
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('erasing the frames erases the card with them', () async {
    final run = make();
    await run.c.read(linkEntriesProvider.future);
    await files.request(id, DateTime.now().toUtc(), style: true);
    await ready(run.c);
    expect(files.styleOf(id).existsSync(), isTrue);
    // The worker lets go of the clip once its status is written; one still
    // being prepared is not erased.
    final clock = Stopwatch()..start();
    while ((await files.readStatus(id))?.state != PrepareState.ready &&
        clock.elapsed < const Duration(seconds: 10)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await run.c.read(prepareWorkerProvider.notifier).eraseFrames();
    expect(files.styleOf(id).existsSync(), isFalse);
    expect(files.burstOf(id, 0).existsSync(), isFalse);
  }, timeout: const Timeout(Duration(seconds: 40)));
}
