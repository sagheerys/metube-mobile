import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/speech/speech_catalog.dart';
import 'package:metube_desktop/data/speech/speech_clip.dart';
import 'package:metube_desktop/data/speech/speech_engine.dart';
import 'package:metube_desktop/data/speech/speech_files.dart';
import 'package:metube_desktop/data/speech/speech_queue.dart';
import 'package:metube_desktop/data/speech/speech_settings.dart';
import 'package:metube_desktop/data/speech/speech_task.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'support/shell_harness.dart' show FakePlayer;

/// Engine and model present without the real files.
class ReadyFiles extends SpeechFiles {
  ReadyFiles(super.root, {this.engineOk = true, this.modelOk = true});

  final bool engineOk;
  final bool modelOk;

  @override
  Future<bool> engineIntact() async => engineOk;

  @override
  bool modelPresent(SpeechModel m) => modelOk;
}

/// One engine run that writes [output] where whisper.cpp would, then
/// exits with [code] once [finish] completes.
class FakeRun implements SpeechRun {
  FakeRun(this.job, {this.output, this.code = 0});

  final WhisperJob job;
  final String? output;
  final int code;
  final finish = Completer<void>();
  final progressOut = StreamController<int>.broadcast();
  int freezes = 0, resumes = 0;
  bool killed = false;

  @override
  Stream<int> get progress => progressOut.stream;

  @override
  late final Future<int> exitCode = finish.future.then((_) {
    if (output case final o?) File(job.outputPath).writeAsStringSync(o);
    return killed ? -1 : code;
  });

  @override
  void freeze() => freezes++;
  @override
  void resume() => resumes++;
  @override
  void kill() {
    killed = true;
    if (!finish.isCompleted) finish.complete();
  }
}

String heardJson(String language, List<String> lines) => jsonEncode({
  'params': {'language': 'auto'},
  'result': {'language': language},
  'transcription': [
    for (final (i, t) in lines.indexed)
      {
        'offsets': {'from': i * 2000, 'to': i * 2000 + 2000},
        'text': ' $t',
      },
  ],
});

/// The sound as the engine writes it: a 44-byte header and [seconds] of
/// 16 kHz mono 16-bit silence.
Future<AudioOutcome> Function({
  required String source,
  required Map<String, String> headers,
  required File into,
  required File stop,
  Duration? expected,
})
extractWith(AudioOutcome outcome, {int seconds = 30}) =>
    ({
      required source,
      required headers,
      required into,
      required stop,
      expected,
    }) async {
      if (outcome == AudioOutcome.done) {
        await into.writeAsBytes(List.filled(44 + seconds * 32000, 0));
      }
      return outcome;
    };

/// Waits for [ok], since the fakes still write real files.
Future<void> until(
  bool Function() ok, {
  Duration within = const Duration(seconds: 20),
}) async {
  final clock = Stopwatch()..start();
  while (!ok()) {
    if (clock.elapsed > within) {
      throw TimeoutException('condition not met');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_speech_'));
  // A file written a moment ago may still be held by the virus scanner;
  // it lets go within a second.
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

  const url = 'https://www.instagram.com/reel/DfxtAGGk8NF/';

  group('one clip', () {
    SpeechClip clip({
      SpeechFiles? files,
      AudioOutcome sound = AudioOutcome.done,
      required List<FakeRun> runs,
      String? output,
      int code = 0,
    }) => SpeechClip(
      files: files ?? ReadyFiles(dir),
      extract: extractWith(sound),
      start: (program, job) async {
        final run = FakeRun(job, output: output, code: code);
        runs.add(run);
        scheduleMicrotask(() => run.finish.complete());
        return run;
      },
      model: SpeechModel.accurate,
      canonicalUrl: url,
      source: (url: r'C:\clips\reel.mp4', headers: const {}),
      now: () => DateTime.utc(2026, 11, 18, 12),
    );

    test(
      'what was heard becomes a machine transcript, named by model',
      () async {
        final runs = <FakeRun>[];
        final result = await clip(
          runs: runs,
          output: heardJson('ar', ['في سكيل أسطورية', 'وفكرته بسيطة']),
        ).run();
        final heard = result as SpeechHeard;
        final t = heard.transcript;
        expect(t.source, Transcript.speech);
        expect(t.model, SpeechModel.accurate.id);
        expect(t.language, 'ar');
        expect(t.reader, SubtitleParser.version);
        expect(t.segments.map((s) => s.text), [
          'في سكيل أسطورية',
          'وفكرته بسيطة',
        ]);
        expect(heard.audio, const Duration(seconds: 30));
        // The language is the model's to find, and the voice detector runs.
        expect(runs.single.job.arguments, containsAll(['auto', '--vad']));
      },
    );

    test('nothing of the run is left in the work folder', () async {
      await clip(runs: [], output: heardJson('en', ['hello'])).run();
      final work = Directory('${dir.path}${Platform.pathSeparator}work');
      expect(work.listSync(), isEmpty);
    });

    test(
      'a clip with no sound track is silent, and the engine never runs',
      () async {
        final runs = <FakeRun>[];
        expect(
          await clip(runs: runs, sound: AudioOutcome.noSound).run(),
          isA<SpeechSilent>(),
        );
        expect(runs, isEmpty);
      },
    );

    test('speech the cleaning leaves nothing of is silent too', () async {
      final result = await clip(
        runs: [],
        output: heardJson('ar', ['[Music]']),
      ).run();
      expect(result, isA<SpeechSilent>());
    });

    test('sound that cannot be read is a failure with its reason', () async {
      final result = await clip(runs: [], sound: AudioOutcome.failed).run();
      expect((result as SpeechFailed).failure, SpeechFailure.audio);
    });

    test(
      'an engine that does not match its fingerprints never starts',
      () async {
        final runs = <FakeRun>[];
        final result = await clip(
          files: ReadyFiles(dir, engineOk: false),
          runs: runs,
        ).run();
        expect((result as SpeechFailed).failure, SpeechFailure.engine);
        expect(runs, isEmpty);
      },
    );

    test('an engine that stops with an error leaves no text', () async {
      final result = await clip(runs: [], code: 1).run();
      expect((result as SpeechFailed).failure, SpeechFailure.crashed);
    });

    test(
      'a clip playing freezes the engine, and stopping it resumes',
      () async {
        final runs = <FakeRun>[];
        final c = SpeechClip(
          files: ReadyFiles(dir),
          extract: extractWith(AudioOutcome.done),
          start: (program, job) async {
            final run = FakeRun(job, output: heardJson('en', ['hi']));
            runs.add(run);
            return run;
          },
          model: SpeechModel.fast,
          canonicalUrl: url,
          source: (url: 'x', headers: const {}),
        );
        final done = c.run();
        await until(() => runs.isNotEmpty);
        c.hold(true);
        c.hold(false);
        runs.single.finish.complete();
        expect(await done, isA<SpeechHeard>());
        expect(runs.single.freezes, 1);
        expect(runs.single.resumes, 1);
      },
    );
  });

  test(
    'the progress moves each second, and stands still while a clip plays',
    () async {
      final runs = <FakeRun>[];
      final seen = <int>[];
      final c = SpeechClip(
        files: ReadyFiles(dir),
        extract: extractWith(AudioOutcome.done, seconds: 20),
        start: (program, job) async {
          final run = FakeRun(job, output: heardJson('en', ['hi']));
          runs.add(run);
          return run;
        },
        model: SpeechModel.fast,
        canonicalUrl: url,
        source: (url: 'x', headers: const {}),
        pace: 1.0,
      );
      final done = c.run(onProgress: (p, left) => seen.add(p));
      await until(() => seen.length >= 2);
      expect(seen.last, greaterThan(0));
      c.hold(true);
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      final frozenAt = seen.length;
      await Future<void>.delayed(const Duration(milliseconds: 2200));
      expect(seen.length, frozenAt, reason: 'no progress while frozen');
      c.hold(false);
      await until(() => seen.length > frozenAt);
      runs.single.finish.complete();
      expect(await done, isA<SpeechHeard>());
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );

  group('the queue', () {
    late TranscriptStore store;
    late FakePlayer player;
    late MemoryKeyValueStore prefs;
    late List<FakeRun> runs;
    late bool autoFinish;
    late List<LibraryItem> items;

    setUp(() {
      store = TranscriptStore(Directory('${dir.path}/transcripts'));
      player = FakePlayer();
      prefs = MemoryKeyValueStore();
      runs = [];
      autoFinish = true;
      items = [
        const LibraryItem(
          canonicalUrl: url,
          title: 'Reel',
          localPath: null,
          serverFilename: 'reel.mp4',
          onServer: true,
          duration: Duration(seconds: 43),
        ),
      ];
    });

    ProviderContainer make({SpeechQueueState? restored}) {
      final container = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(prefs),
          playerProvider.overrideWithValue(player),
          transcriptStoreProvider.overrideWithValue(store),
          speechFilesProvider.overrideWithValue(ReadyFiles(dir)),
          audioExtractorProvider.overrideWithValue(
            extractWith(AudioOutcome.done),
          ),
          speechRunStarterProvider.overrideWithValue((program, job) async {
            final run = FakeRun(job, output: heardJson('ar', ['كلام']));
            runs.add(run);
            if (autoFinish) scheduleMicrotask(() => run.finish.complete());
            return run;
          }),
          libraryItemsProvider.overrideWith((ref) async => items),
          apiClientProvider.overrideWithValue(_api),
          initialSpeechSettingsProvider.overrideWithValue(
            const SpeechSettings(on: true),
          ),
          if (restored != null)
            initialSpeechQueueProvider.overrideWithValue(restored),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test(
      'a clip asked for is written down, kept, and leaves the queue',
      () async {
        final c = make();
        await c.read(speechQueueProvider.notifier).add(items.single);
        await until(() => c.read(speechQueueProvider).tasks.isEmpty);
        final kept = await store.readFor(url);
        expect(kept.single.isSpeech, isTrue);
        expect(c.read(speechQueueProvider).tasks, isEmpty);
        // The downloads panel shows it until cleared.
        final finished = c.read(speechQueueProvider).finished.single;
        expect((finished.canonicalUrl, finished.silent), (url, false));
        c.read(speechQueueProvider.notifier).clearFinished();
        expect(c.read(speechQueueProvider).finished, isEmpty);
        expect(
          c.read(speechSettingsProvider).paceOf(SpeechModel.accurate).ratio,
          isNotNull,
        );
      },
    );

    test(
      'no clip starts while one plays; it starts once playback stops',
      () async {
        final c = make();
        player.showPlaying(const [
          PlaylistItem(canonicalUrl: 'other', title: 'x'),
        ]);
        await c.read(speechQueueProvider.notifier).add(items.single);
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(runs, isEmpty);
        player.showPlaying(const [
          PlaylistItem(canonicalUrl: 'other', title: 'x'),
        ], playing: false);
        await until(() => runs.length == 1);
        await until(() => c.read(speechQueueProvider).tasks.isEmpty);
      },
    );

    test('**the guard**: with all AI stopped a clip is still written down, '
        'and one under way goes on: nothing of it is sent', () async {
      autoFinish = false;
      final c = make();
      await c.read(speechQueueProvider.notifier).add(items.single);
      await until(() => runs.isNotEmpty);
      await c.read(aiOffProvider.notifier).set(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(runs.single.killed, isFalse);
      runs.single.finish.complete();
      await until(() => c.read(speechQueueProvider).tasks.isEmpty);
      expect((await store.readFor(url)).single.isSpeech, isTrue);
      // Asked for while it is stopped, a clip runs all the same.
      await store.remove(url);
      await c.read(speechQueueProvider.notifier).add(items.single);
      await until(() => runs.length == 2);
      runs.last.finish.complete();
      await until(() => c.read(speechQueueProvider).tasks.isEmpty);
    });

    test('playback that begins mid-run freezes the engine', () async {
      autoFinish = false;
      final c = make();
      await c.read(speechQueueProvider.notifier).add(items.single);
      await until(() => runs.isNotEmpty);
      player.showPlaying(const [
        PlaylistItem(canonicalUrl: 'other', title: 'x'),
      ]);
      await until(() => runs.single.freezes == 1);
      runs.single.finish.complete();
      await until(() => c.read(speechQueueProvider).tasks.isEmpty);
    });

    test('a clip deleted while it waited is dropped, not run', () async {
      final c = make();
      items = [];
      await c
          .read(speechQueueProvider.notifier)
          .add(
            const LibraryItem(canonicalUrl: url, title: 'Reel', onServer: true),
          );
      await until(() => c.read(speechQueueProvider).tasks.isEmpty);
      expect(runs, isEmpty);
    });

    test(
      'the queue survives a restart, and a run cut by it waits again',
      () async {
        final c = make();
        autoFinish = false;
        await c.read(speechQueueProvider.notifier).setPaused(true);
        await c.read(speechQueueProvider.notifier).add(items.single);
        final back = await SpeechQueueState.read(prefs);
        expect(back.paused, isTrue);
        expect(back.tasks.single.canonicalUrl, url);
        expect(back.tasks.single.phase, SpeechTaskPhase.waiting);
      },
    );

    test('a failure is kept with its reason and can be tried again', () async {
      items = [
        const LibraryItem(canonicalUrl: url, title: 'Reel', onServer: false),
      ];
      final c = make();
      await c.read(speechQueueProvider.notifier).add(items.single);
      await until(
        () =>
            c.read(speechQueueProvider).taskOf(url)?.phase ==
            SpeechTaskPhase.failed,
      );
      final task = c.read(speechQueueProvider).taskOf(url)!;
      expect(task.phase, SpeechTaskPhase.failed);
      expect(task.failure, SpeechFailure.noSource);
      final back = await SpeechQueueState.read(prefs);
      expect(back.tasks.single.failure, SpeechFailure.noSource);
    });
  });

  group('the speech transcript in another language', () {
    test(
      'is shown, since it was asked for; subtitles in one are not',
      () async {
        final store = TranscriptStore(Directory('${dir.path}/t'));
        Transcript one(String source) => Transcript(
          canonicalUrl: url,
          language: 'fr',
          source: source,
          fetchedAt: DateTime.utc(2026, 11, 18),
          segments: [
            TranscriptSegment(
              start: Duration.zero,
              end: const Duration(seconds: 2),
              text: 'bonjour',
            ),
          ],
        );
        Future<Transcript?> read() {
          final c = ProviderContainer(
            overrides: [transcriptStoreProvider.overrideWithValue(store)],
          );
          addTearDown(c.dispose);
          return c.read(
            transcriptForProvider((canonicalUrl: url, serverFilename: null))
                .future,
          );
        }

        await store.write(one(Transcript.captions));
        expect(await read(), isNull);
        await store.write(one(Transcript.speech));
        expect((await read())!.isSpeech, isTrue);
      },
    );
  });

  test('the queue file keeps a failure and drops what was running', () {
    final tasks = [
      const SpeechTask(
        canonicalUrl: 'a',
        title: 'A',
        phase: SpeechTaskPhase.running,
        percent: 40,
      ),
      const SpeechTask(
        canonicalUrl: 'b',
        title: 'B',
        phase: SpeechTaskPhase.failed,
        failure: SpeechFailure.audio,
      ),
    ];
    final back = SpeechTask.decodeAll(SpeechTask.encodeAll(tasks));
    expect(back[0].phase, SpeechTaskPhase.waiting);
    expect(back[1].failure, SpeechFailure.audio);
    expect(SpeechTask.decodeAll('not json'), isEmpty);
  });
}

/// The server's client, for the clips read from the server. Nothing is
/// fetched: the extractor is a fake.
final _api = MeTubeApiClient(
  config: ServerConfig(baseUrl: 'http://192.0.2.1:8081'),
);
