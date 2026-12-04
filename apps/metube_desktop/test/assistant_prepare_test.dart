import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/frame_sheets.dart';
import 'package:metube_desktop/data/link/link_assistants.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/link/prepare_worker.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/screen/screen_engine.dart';
import 'package:metube_desktop/data/speech/speech_engine.dart';
import 'package:metube_desktop/data/speech/speech_files.dart';
import 'package:metube_desktop/data/speech/speech_settings.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/settings/assistant/assistant_style_card.dart';
import 'package:metube_desktop/features/settings/simple_panes.dart';
import 'package:metube_desktop/shell/ember_dialog.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart' show MTSwitch;

import 'desktop_matrix.dart';
import 'speech_test.dart'
    show FakeRun, ReadyFiles, extractWith, heardJson, until;
import 'support/shell_harness.dart';

const _kids = 'https://www.youtube.com/watch?v=kids1';
const _talk = 'https://www.youtube.com/watch?v=talk1';

/// A grey frame of [shade], as the player would write it.
List<int> _frame(int shade, {int width = 360, int height = 640}) {
  final picture = img.Image(width: width, height: height);
  img.fill(picture, color: img.ColorRgb8(shade, shade, shade));
  return img.encodeJpg(picture);
}

/// A picture of its own, 16 by 16 cells of shades drawn from [seed]: each
/// [base] plus up to [spread], so no two are the same picture.
List<int> _own(int seed, {int base = 0, int spread = 256}) {
  final random = Random(seed);
  final picture = img.Image(width: 64, height: 32);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      final s = (base + random.nextInt(spread)).clamp(0, 255);
      img.fillRect(
        picture,
        x1: x * 4,
        y1: y * 2,
        x2: x * 4 + 3,
        y2: y * 2 + 1,
        color: img.ColorRgb8(s, s, s),
      );
    }
  }
  return img.encodeJpg(picture);
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_prepare_'));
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

  group('the worker', () {
    late Directory data;
    late List<LibraryItem> library;
    late PrepareFiles files;

    setUp(() {
      data = Directory('${dir.path}/data')..createSync();
      files = PrepareFiles(data);
      library = [
        for (final (url, folder) in [(_kids, 'Kids'), (_talk, 'Talks')])
          LibraryItem(
            canonicalUrl: url,
            title: folder,
            onServer: false,
            localPath: (File(
              '${dir.path}/$folder.mp4',
            )..writeAsStringSync('x')).path,
            serverFilename: '$folder/$folder.mp4',
          ),
      ];
    });

    ProviderContainer make(
      LinkSettings settings, {
      bool speech = false,
      List<Override> also = const [],
    }) {
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          libraryItemsProvider.overrideWith((ref) async => library),
          playlistsProvider.overrideWith((ref) async => const []),
          if (speech) ...[
            // Beside the snapshot, as in the app's data folder.
            transcriptStoreProvider.overrideWithValue(
              TranscriptStore(Directory('${data.path}/transcripts')),
            ),
            playerProvider.overrideWithValue(FakePlayer()),
            speechFilesProvider.overrideWithValue(ReadyFiles(dir)),
            audioExtractorProvider.overrideWithValue(
              extractWith(AudioOutcome.done),
            ),
            speechRunStarterProvider.overrideWithValue((program, job) async {
              final run = FakeRun(job, output: heardJson('ar', ['كلام']));
              scheduleMicrotask(() => run.finish.complete());
              return run;
            }),
            initialSpeechSettingsProvider.overrideWithValue(
              const SpeechSettings(on: true),
            ),
          ] else
            transcriptStoreProvider.overrideWithValue(null),
          apiClientProvider.overrideWithValue(null),
          ...also,
          linkDataFolderProvider.overrideWithValue(data),
          initialLinkSettingsProvider.overrideWithValue(settings),
          loggerProvider.overrideWithValue(
            MTLogger(filePath: '${dir.path}/log.txt'),
          ),
          frameTakerProvider.overrideWithValue(({
            required source,
            required headers,
            required into,
            required stop,
            spacing = FrameSpacing.screen,
            onProgress,
          }) async {
            expect(spacing, FrameSpacing.assistant);
            await into.create(recursive: true);
            // Four frames three seconds apart, the last two alike.
            for (final (i, shade) in [20, 120, 220, 220].indexed) {
              File('${into.path}/${'${i * 3000}'.padLeft(9, '0')}.jpg')
                  .writeAsBytesSync(_frame(shade));
              onProgress?.call(i + 1, 4);
            }
            return FrameOutcome.done;
          }),
        ],
      );
      addTearDown(c.dispose);
      c.listen(linkSnapshotWriterProvider, (_, _) {});
      c.listen(prepareWorkerProvider, (_, _) {});
      return c;
    }

    const allowed = LinkSettings(on: true, whole: true, prepare: true);

    Future<void> ask(String url, {DateTime? at}) async {
      await files.request(clipIdFor(url), at ?? DateTime.now().toUtc());
    }

    test('a request in the scope leaves frames, sheets and a status', () async {
      final c = make(allowed);
      await c.read(linkEntriesProvider.future);
      await ask(_kids);
      final id = clipIdFor(_kids);
      await until(
        () => c.read(prepareWorkerProvider)[id]?.state == PrepareState.ready,
      );
      // Written for the companion right after it is shown; on a machine busy
      // with other suites that takes longer than a moment.
      PrepareStatus? read;
      final clock = Stopwatch()..start();
      while ((read = await files.readStatus(id))?.state != PrepareState.ready &&
          clock.elapsed < const Duration(seconds: 10)) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final status = read!;
      expect(status.state, PrepareState.ready);
      // The two alike frames are one.
      expect(status.frames, [0, 3000, 6000]);
      expect(status.sheets, [
        [0, 3000, 6000],
      ]);
      expect(files.sheetOf(id, 0).existsSync(), isTrue);
      expect(files.frameOf(id, 3000).existsSync(), isTrue);
      expect(status.expiresAt, isNotNull);
      // No transcript store, no screen reader: said, not tried.
      expect(status.speech, PreparePart.off);
      expect(status.screen, PreparePart.off);
      expect(files.requestOf(id).existsSync(), isFalse);
      expect(await files.isAlive(DateTime.now().toUtc()), isTrue);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('**the guard**: subtitles the server keeps beside the file are '
        'told as read from the server now, not as had before', () async {
      final c = make(
        allowed,
        speech: true,
        also: [
          transcriptForProvider.overrideWith(
            (ref, key) async => Transcript(
              canonicalUrl: key.canonicalUrl,
              language: 'en',
              source: 'captions',
              fetchedAt: DateTime.utc(2026, 11, 22),
              segments: const [],
            ),
          ),
        ],
      );
      await c.read(linkEntriesProvider.future);
      await ask(_kids);
      final id = clipIdFor(_kids);
      await until(
        () => c.read(prepareWorkerProvider)[id]?.state == PrepareState.ready,
      );
      expect(c.read(prepareWorkerProvider)[id]!.speech, PreparePart.server);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('a clip with no transcript is transcribed through the queue, and '
        'the snapshot lists it before the clip is called ready', () async {
      final c = make(allowed, speech: true);
      await c.read(linkEntriesProvider.future);
      await ask(_kids);
      final id = clipIdFor(_kids);
      await until(
        () => c.read(prepareWorkerProvider)[id]?.state == PrepareState.ready,
      );
      expect(c.read(prepareWorkerProvider)[id]!.speech, PreparePart.done);
      final store = TranscriptStore(Directory('${data.path}/transcripts'));
      expect((await store.readFor(_kids)).single.isSpeech, isTrue);
      final snap = LibrarySnapshot.decode(
        LinkFiles(data).snapshot.readAsStringSync(),
      )!;
      expect(snap.clip(id)!.transcripts.single.source, 'asr');
      expect(snap.prepare, isTrue);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('with the switch off, a request is dropped unread', () async {
      final c = make(const LinkSettings(on: true, whole: true));
      await c.read(linkEntriesProvider.future);
      await ask(_kids);
      await until(() => !files.requestOf(clipIdFor(_kids)).existsSync());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(c.read(prepareWorkerProvider), isEmpty);
      expect(files.prepared.existsSync(), isFalse);
      expect(files.alive.existsSync(), isFalse);
    });

    test('a request for a clip outside the scope is given nothing', () async {
      final c = make(
        const LinkSettings(on: true, folders: {'Kids'}, prepare: true),
      );
      await c.read(linkEntriesProvider.future);
      await ask(_talk);
      await until(() => !files.requestOf(clipIdFor(_talk)).existsSync());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(c.read(prepareWorkerProvider), isEmpty);
      expect(files.prepared.existsSync(), isFalse);
    });

    test('a request written long ago is dropped', () async {
      final c = make(allowed);
      await c.read(linkEntriesProvider.future);
      await ask(
        _kids,
        at: DateTime.now().toUtc().subtract(const Duration(minutes: 11)),
      );
      await until(() => !files.requestOf(clipIdFor(_kids)).existsSync());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(c.read(prepareWorkerProvider), isEmpty);
    });

    test('frames past their 24 hours are erased when Ember opens', () async {
      final id = clipIdFor(_kids);
      final old = DateTime.now().toUtc().subtract(const Duration(days: 2));
      await files.writeStatus(
        PrepareStatus(
          clip: id,
          state: PrepareState.ready,
          askedAt: old,
          expiresAt: old.add(PrepareLimits.frameLife),
          frames: const [0],
          sheets: const [
            [0],
          ],
        ),
      );
      files.frameOf(id, 0).writeAsBytesSync(_frame(10));
      make(allowed);
      await until(() => !files.folderOf(id).existsSync());
    });

    test('**the guard**: a worker closed while it looks at its inbox reads '
        'nothing from the closed window', () async {
      // Closed at a different moment of its first look each time: one of
      // them lands in a wait, as a window closing or a test ending does.
      for (var i = 0; i < 30; i++) {
        final c = make(allowed);
        await c.read(linkEntriesProvider.future);
        await Future<void>.delayed(Duration(milliseconds: i % 6));
        c.dispose();
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });

    test('a clip left half done by a closed app says so', () async {
      final id = clipIdFor(_kids);
      await files.writeStatus(
        PrepareStatus(
          clip: id,
          state: PrepareState.working,
          askedAt: DateTime.now().toUtc(),
          step: PrepareStep.speech,
        ),
      );
      final c = make(allowed);
      await until(() => c.read(prepareWorkerProvider)[id] != null);
      expect(c.read(prepareWorkerProvider)[id]!.failure, PrepareFailure.closed);
    });
  });

  test('sheets hold nine frames, each labelled, at most ten sheets', () async {
    final raw = Directory('${dir.path}/raw')..createSync();
    for (var i = 0; i < 100; i++) {
      File('${raw.path}/${'${i * 3000}'.padLeft(9, '0')}.jpg')
          .writeAsBytesSync(_own(i));
    }
    final files = PrepareFiles(Directory('${dir.path}/d'));
    await files.folderOf(clipIdFor(_kids)).create(recursive: true);
    final made = await composeFrames(
      raw: raw,
      files: files,
      clip: clipIdFor(_kids),
    );
    expect(made.sheets, hasLength(PrepareLimits.maxSheets));
    expect(made.sheets.first, hasLength(9));
    expect(made.frames, hasLength(90));
    final sheet = img.decodeJpg(
      files.sheetOf(clipIdFor(_kids), 0).readAsBytesSync(),
    )!;
    // Three wide frames across.
    expect(sheet.width, greaterThan(sheet.height));
  });

  test('**the guard**: in a long clip, a scene too short for frames spread '
      'evenly still reaches the sheets', () async {
    final raw = Directory('${dir.path}/raw')..createSync();
    for (var i = 0; i < 270; i++) {
      // One scene that keeps moving a little, and a page shown for only
      // two frames: ninety frames picked evenly, or picks that fill the
      // widest stretches first, would both miss the page.
      File('${raw.path}/${'${i * 3000}'.padLeft(9, '0')}.jpg').writeAsBytesSync(
        i == 103 || i == 104
            ? _frame(230, width: 64, height: 36)
            : _own(i, base: 40, spread: 20),
      );
    }
    final files = PrepareFiles(Directory('${dir.path}/d'));
    await files.folderOf(clipIdFor(_kids)).create(recursive: true);
    final heard = <int>[];
    final made = await composeFrames(
      raw: raw,
      files: files,
      clip: clipIdFor(_kids),
      onProgress: heard.add,
    );
    expect(made.frames, hasLength(PrepareLimits.maxFrames));
    expect(made.frames, contains(103 * 3000));
    // The share keeps rising to the end, so a long clip never looks stuck.
    expect(heard, orderedEquals([...heard]..sort()));
    expect(heard.last, 100);
    expect(heard.length, greaterThan(20));
    expect(made.frames.first, 0);
  });

  test('**the guard**: a picture a long clip keeps coming back to reaches '
      'the sheets once', () async {
    final raw = Directory('${dir.path}/raw')..createSync();
    // The same picture every ninth frame, like a presenter the clip cuts
    // back to between pages.
    bool back(int i) => i % 9 == 4;
    for (var i = 0; i < 270; i++) {
      File('${raw.path}/${'${i * 3000}'.padLeft(9, '0')}.jpg').writeAsBytesSync(
        back(i)
            ? _frame(230, width: 64, height: 36)
            : _own(i, base: 40, spread: 20),
      );
    }
    final files = PrepareFiles(Directory('${dir.path}/d'));
    await files.folderOf(clipIdFor(_kids)).create(recursive: true);
    final made = await composeFrames(
      raw: raw,
      files: files,
      clip: clipIdFor(_kids),
    );
    expect(made.frames, hasLength(PrepareLimits.maxFrames));
    expect(made.frames.where((ms) => back(ms ~/ 3000)), hasLength(1));
  });

  group('the page', () {
    ShellHarness harness(
      LinkSettings settings, {
      Map<String, PrepareStatus> jobs = const {},
      String title = 'Three copies, no fewer',
      List<Override> also = const [],
      List<LinkLogEntry>? log,
    }) => ShellHarness(
      library: [
        LibraryItem(
          canonicalUrl: _kids,
          title: title,
          onServer: true,
          serverFilename: 'Kids/a.mp4',
        ),
      ],
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        installedVersionProvider.overrideWith((ref) async => '0.1.0'),
        channelsProvider.overrideWith((ref) async => const ChannelsState([])),
        initialLinkSettingsProvider.overrideWithValue(settings),
        assistantStatusProvider.overrideWith((ref) async => const []),
        companionPresentProvider.overrideWith((ref) async => true),
        companionExeProvider.overrideWithValue(
          File(r'C:\Ember\metube-mcp.exe'),
        ),
        linkLogProvider.overrideWith(
          (ref) async =>
              log ??
              [
                LinkLogEntry(
                  at: DateTime.now(),
                  tool: 'metube_get_frames',
                  clip: clipIdFor(_kids),
                  results: 18,
                  chars: 900,
                ),
                LinkLogEntry(
                  at: DateTime.now(),
                  tool: 'metube_prepare_clip',
                  clip: clipIdFor(_kids),
                  chars: 300,
                ),
              ],
        ),
        playlistsProvider.overrideWith((ref) async => const []),
        prepareWorkerProvider.overrideWith(() => _HeldWorker(jobs)),
        ...also,
      ],
    );

    Future<void> go(WidgetTester tester) async {
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .go('/settings/assistant');
      await tester.pumpAndSettle();
    }

    Future<void> open(
      WidgetTester tester,
      LinkSettings settings, {
      Map<String, PrepareStatus> jobs = const {},
      String title = 'Three copies, no fewer',
      List<Override> also = const [],
      List<LinkLogEntry>? log,
    }) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      await tester.pumpWidget(
        harness(settings, jobs: jobs, title: title, also: also, log: log).app(),
      );
      await tester.pumpAndSettle();
      await go(tester);
    }

    final now = DateTime.now().toUtc();
    final jobs = {
      'c_0000000000000001': PrepareStatus(
        clip: clipIdFor(_kids),
        state: PrepareState.working,
        askedAt: now,
        step: PrepareStep.speech,
        percent: 34,
      ),
      'c_0000000000000002': PrepareStatus(
        clip: 'c_0000000000000002',
        state: PrepareState.ready,
        askedAt: now.subtract(const Duration(hours: 3)),
        expiresAt: now.add(const Duration(hours: 21, minutes: 30)),
        frames: [for (var i = 0; i < 18; i++) i * 3000],
      ),
      'c_0000000000000003': PrepareStatus(
        clip: 'c_0000000000000003',
        state: PrepareState.failed,
        askedAt: now.subtract(const Duration(hours: 5)),
        failure: PrepareFailure.frames,
      ),
    };

    testWidgets('turning preparing on asks first, and cancel keeps it off', (
      tester,
    ) async {
      await open(tester, const LinkSettings(on: true));
      final title = find.text('Allow preparing clips and seeing their frames');
      expect(title, findsOneWidget);
      final line = find.descendant(
        of: find.ancestor(of: title, matching: find.byType(SwitchLine)),
        matching: find.byType(MTSwitch),
      );
      expect(find.textContaining('sees no pictures'), findsOneWidget);
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.text('Does not see'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.textContaining('sees no pictures'), findsOneWidget);
      await tester.tap(line);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Works only while Ember is open'),
        findsOneWidget,
      );
      // Transcription is not set up in the harness, and the page says so.
      expect(find.textContaining('Transcription is off'), findsOneWidget);
    });

    testWidgets('what the assistant had prepared, and what it read', (
      tester,
    ) async {
      await open(
        tester,
        const LinkSettings(on: true, whole: true, prepare: true),
        jobs: jobs,
      );
      expect(find.text('Clips the assistant prepared'), findsOneWidget);
      expect(find.text('Preparing now · transcribing · 34%'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.textContaining('18 frames'), findsNWidgets(2));
      expect(find.textContaining('frames erased in 21 hours'), findsOneWidget);
      expect(
        find.text(
          'Not done: the server did not answer while fetching the clip',
        ),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Took frames'), findsOneWidget);
      expect(find.textContaining('Three copies, no fewer'), findsWidgets);
      expect(find.text('Asked to prepare a clip'), findsOneWidget);
    });

    testWidgets('**the guard**: checking on a clip under way reads apart from '
        'asking for it, and the style card has its own line', (tester) async {
      LinkLogEntry call(String tool, [String? state]) => LinkLogEntry(
        at: DateTime.now(),
        tool: tool,
        clip: clipIdFor(_kids),
        state: state,
        chars: 300,
      );
      await open(
        tester,
        const LinkSettings(on: true, whole: true, prepare: true),
        log: [
          call('metube_get_style_card'),
          call('metube_prepare_clip', 'ready'),
          call('metube_prepare_clip', 'preparing'),
          call('metube_prepare_clip', 'asked'),
          // From a companion before the state was written.
          call('metube_prepare_clip'),
        ],
      );
      expect(find.text('Asked to prepare a clip'), findsNWidgets(2));
      expect(find.text('Checked on preparing a clip'), findsNWidgets(2));
      expect(find.text("Took a clip's style card"), findsOneWidget);
      expect(find.text('Used a tool'), findsNothing);
    });

    testWidgets('clips studied together have their line, with how many', (
      tester,
    ) async {
      await open(
        tester,
        const LinkSettings(on: true, whole: true, prepare: true),
        log: [
          LinkLogEntry(
            at: DateTime.now(),
            tool: 'metube_study_styles',
            results: 4,
            chars: 2000,
          ),
        ],
      );
      expect(find.text("Studied clips' style together"), findsOneWidget);
      expect(find.text('4 clips'), findsOneWidget);
    });

    testWidgets("asking for a clip's file has its line, with the clip", (
      tester,
    ) async {
      await open(
        tester,
        const LinkSettings(on: true, whole: true, prepare: true),
        log: [
          LinkLogEntry(
            at: DateTime.now(),
            tool: 'metube_get_local_file',
            clip: clipIdFor(_kids),
            chars: 400,
          ),
        ],
      );
      expect(find.text("Asked where a clip's file is"), findsOneWidget);
      expect(find.text('Used a tool'), findsNothing);
    });

    testWidgets('a copy fetched from the server has its own lines: asked, '
        'then checked on', (tester) async {
      LinkLogEntry line(String state, int minutes) => LinkLogEntry(
        at: DateTime.now().subtract(Duration(minutes: minutes)),
        tool: 'metube_get_local_file',
        clip: clipIdFor(_kids),
        state: state,
        chars: 400,
      );
      await open(
        tester,
        const LinkSettings(on: true, whole: true, prepare: true),
        log: [line('asked', 3), line('fetching', 2), line('ready', 1)],
      );
      expect(find.text('Asked to fetch a clip from your server'), findsOne);
      expect(find.text('Checked on fetching a clip'), findsOneWidget);
      expect(find.text("Asked where a clip's file is"), findsOneWidget);
    });

    testWidgets('an English title reads left to right under Arabic', (
      tester,
    ) async {
      // Laid out right to left, the trailing underscores would come first.
      const title = 'Video by someone___';
      ShellHarness.useArabic(tester);
      await open(
        tester,
        const LinkSettings(on: true, whole: true, prepare: true),
        jobs: jobs,
        title: title,
      );
      final shown = tester.widgetList<Text>(find.text(title)).toList();
      // The prepared clip and the log line about preparing it.
      expect(shown, hasLength(2));
      for (final t in shown) {
        expect(t.textDirection, TextDirection.ltr);
      }
    });

    testWidgets('fits every window, text size and language', (tester) async {
      await expectNoOverflow(
        tester,
        () => harness(
          const LinkSettings(on: true, whole: true, prepare: true),
          jobs: jobs,
        ).app(),
        then: go,
      );
    });

    group('the style card', () {
      const card = StyleCard(
        lengthMs: 43000,
        changes: [1600, 3200, 20000, 31000],
        bursts: [
          [0, 200, 400, 600, 800, 1000],
          [19500, 19700, 19900, 20100, 20300, 20500],
        ],
        words: StyleWords(perSecond: 2.8, perWord: false),
        screen: StyleScreen(lines: 31),
        colours: [
          StyleColour(rgb: 0x1E1A17, percent: 34),
          StyleColour(rgb: 0xF4EFE6, percent: 22),
        ],
        silencePercent: 3,
        speechPercent: 88,
      );
      final studied = {
        'c_0000000000000001': PrepareStatus(
          clip: clipIdFor(_kids),
          state: PrepareState.ready,
          askedAt: now,
          expiresAt: now.add(const Duration(hours: 23, minutes: 30)),
          frames: [for (var i = 0; i < 48; i++) i * 900],
          styleAsked: true,
          style: PreparePart.done,
        ),
        'c_0000000000000002': PrepareStatus(
          clip: 'c_0000000000000002',
          state: PrepareState.working,
          askedAt: now,
          step: PrepareStep.style,
          percent: 64,
          styleAsked: true,
        ),
      };

      testWidgets('**the guard**: measuring is a step of its own, and a '
          'studied clip offers its card', (tester) async {
        await open(
          tester,
          const LinkSettings(on: true, whole: true, prepare: true),
          jobs: studied,
        );
        expect(
          find.text('Preparing now · measuring its style · 64%'),
          findsOneWidget,
        );
        // Each part of the line is wrapped in direction marks.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Text &&
                (w.data ?? '').contains('48 frames') &&
                w.data!.contains('style card'),
          ),
          findsOneWidget,
        );
        expect(find.text('View the card'), findsOneWidget);
      });

      testWidgets('**the guard**: the card shows what the assistant got, '
          'read from the file, and nothing about music', (tester) async {
        final data = Directory('${dir.path}/link_data')..createSync();
        final files = PrepareFiles(data);
        await tester.runAsync(() => files.writeStyle(clipIdFor(_kids), card));
        await open(
          tester,
          const LinkSettings(on: true, whole: true, prepare: true),
          jobs: studied,
          also: [linkDataFolderProvider.overrideWithValue(data)],
        );
        await tester.ensureVisible(find.text('View the card'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View the card'));
        // The card is read from disk in more than one step, each finishing
        // in real time.
        for (
          var i = 0;
          i < 20 && find.byType(AlertDialog).evaluate().isEmpty;
          i++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(find.text('Style card'), findsOneWidget);
        expect(
          find.textContaining('4 changes of scene in 43.0 s'),
          findsOneWidget,
        );
        expect(
          find.textContaining('shortest 1.6 s, longest 16.8 s'),
          findsOneWidget,
        );
        expect(find.textContaining('2 bursts at the opening'), findsOneWidget);
        expect(find.textContaining('About 2.8 words a second'), findsOneWidget);
        expect(find.textContaining('sentence timing only'), findsOneWidget);
        expect(
          find.text('31 lines read · about 43.3 a minute'),
          findsOneWidget,
        );
        expect(find.textContaining('3% silence'), findsOneWidget);
        expect(find.textContaining('speech in 88%'), findsOneWidget);
        expect(find.text('34%'), findsOneWidget);
        expect(
          find.textContaining('Music and its beat are not measured'),
          findsOneWidget,
        );
      });

      testWidgets('a card already erased says so instead of showing nothing', (
        tester,
      ) async {
        final data = Directory('${dir.path}/link_empty')..createSync();
        await open(
          tester,
          const LinkSettings(on: true, whole: true, prepare: true),
          jobs: studied,
          also: [linkDataFolderProvider.overrideWithValue(data)],
        );
        await tester.ensureVisible(find.text('View the card'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View the card'));
        // The card is read from disk in more than one step, each finishing
        // in real time.
        for (
          var i = 0;
          i < 20 && find.byType(AlertDialog).evaluate().isEmpty;
          i++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(
          find.text("This card was erased with the clip's frames."),
          findsOneWidget,
        );
      });

      testWidgets('the card fits every window, text size and language', (
        tester,
      ) async {
        await expectNoOverflow(
          tester,
          () => harness(
            const LinkSettings(on: true, whole: true, prepare: true),
            jobs: studied,
          ).app(),
          then: (tester) async {
            await go(tester);
            unawaited(
              showEmberDialog<void>(
                context: tester.element(find.byType(EmberSidebar)),
                builder: (_) => StyleCardDialog(
                  job: studied.values.first,
                  title: 'Five morning habits that changed my day',
                  card: card,
                  files: PrepareFiles(Directory('${dir.path}/none')),
                ),
              ),
            );
          },
        );
      });
    });
  });
}

/// The worker, its clips set by the test.
class _HeldWorker extends PrepareWorker {
  _HeldWorker(this.jobs);

  final Map<String, PrepareStatus> jobs;

  @override
  Map<String, PrepareStatus> build() => {
    for (final j in jobs.values) j.clip: j,
  };
}
