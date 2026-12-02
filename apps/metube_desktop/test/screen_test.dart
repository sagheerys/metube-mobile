import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/screen/screen_data.dart';
import 'package:metube_desktop/data/screen/screen_engine.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/screen/screen_action.dart';
import 'package:metube_desktop/features/screen/screen_switch.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'speech_test.dart' show until;
import 'support/shell_harness.dart';

const _url = 'https://youtu.be/PwV9C0mD2Qo';

/// What the readers would return for a frame: one English line.
Map<String, Object> _read(String path, String text) => {
  'path': path,
  'read': {
    'en': [
      {
        'words': [
          for (final (i, w) in text.split(' ').indexed)
            {'t': w, 'x': 10 + i * 80, 'y': 20, 'w': 70, 'h': 20},
        ],
      },
    ],
  },
};

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_screen_'));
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

  group('reading a clip', () {
    late ScreenTextStore store;
    late List<int> progress;
    late FrameOutcome frames;
    late Set<String> languages;
    late Completer<void> ocrGate;

    setUp(() {
      store = ScreenTextStore(Directory('${dir.path}/ai/screen'));
      progress = [];
      frames = FrameOutcome.done;
      languages = {'ar', 'en'};
      ocrGate = Completer()..complete();
    });

    ProviderContainer make({LibraryItem? item}) {
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          screenStoreProvider.overrideWithValue(store),
          screenWorkProvider.overrideWithValue(Directory('${dir.path}/work')),
          ocrLanguagesProvider.overrideWithValue(() async => languages),
          apiClientProvider.overrideWithValue(null),
          libraryItemsProvider.overrideWith((ref) async => [?item]),
          frameTakerProvider.overrideWithValue(({
            required source,
            required headers,
            required into,
            required stop,
            spacing = FrameSpacing.screen,
            onProgress,
          }) async {
            if (frames != FrameOutcome.done) return frames;
            await into.create(recursive: true);
            for (final ms in [0, 1500, 3000]) {
              File('${into.path}/${'$ms'.padLeft(9, '0')}.jpg')
                  .writeAsStringSync('x');
              onProgress?.call(ms ~/ 1500 + 1, 3);
            }
            return FrameOutcome.done;
          }),
          screenOcrProvider.overrideWithValue(({
            required pictures,
            required languages,
            required work,
            onProgress,
          }) async {
            await ocrGate.future;
            for (var i = 1; i <= pictures.length; i++) {
              onProgress?.call(i);
            }
            return jsonEncode([
              for (final p in pictures)
                _read(
                  p.path,
                  p.path.endsWith('003000.jpg')
                      ? 'Next slide'
                      : 'Claude Code + Ollama',
                ),
            ]);
          }),
        ],
      );
      c.listen(screenReaderProvider, (_, next) {
        if (next[_url] case final job?) progress.add(job.percent);
      });
      addTearDown(c.dispose);
      return c;
    }

    final local = LibraryItem(
      canonicalUrl: _url,
      title: 'Talk',
      onServer: false,
      localPath: '${Directory.systemTemp.path}/talk.webm',
    );

    setUp(() => File(local.localPath!).writeAsStringSync('x'));

    test(
      'frames and readers give its lines, kept, with the share moving',
      () async {
        final c = make(item: local);
        await c.read(screenReaderProvider.notifier).read(local);
        final text = (await store.read(_url))!;
        expect(text.lines.map((l) => (l.at.inMilliseconds, l.text)), [
          (0, 'Claude Code + Ollama'),
          (3000, 'Next slide'),
        ]);
        expect(progress, containsAllInOrder([11, 33, 100]));
        expect(c.read(screenReaderProvider), isEmpty);
        expect(Directory('${dir.path}/work').listSync(), isEmpty);
      },
    );

    test('sound alone is read as no writing, and kept as such', () async {
      frames = FrameOutcome.noPicture;
      final c = make(item: local);
      await c.read(screenReaderProvider.notifier).read(local);
      expect((await store.read(_url))!.isEmpty, isTrue);
    });

    test('with no reading language installed it says so', () async {
      languages = {};
      final c = make(item: local);
      await c.read(screenReaderProvider.notifier).read(local);
      final job = c.read(screenReaderProvider)[_url]!;
      expect(job.failure, ScreenFailure.languages);
      expect(await store.read(_url), isNull);
    });

    test('a clip neither here nor on the server says why', () async {
      const away = LibraryItem(
        canonicalUrl: _url,
        title: 'Gone',
        onServer: false,
      );
      final c = make(item: away);
      await c.read(screenReaderProvider.notifier).read(away);
      expect(
        c.read(screenReaderProvider)[_url]!.failure,
        ScreenFailure.noSource,
      );
    });

    test('**the guard**: with all AI stopped the screen is still read, and '
        'a reading under way goes on: nothing of it is sent', () async {
      ocrGate = Completer();
      final c = make(item: local);
      final reading = c.read(screenReaderProvider.notifier).read(local);
      await until(
        () => c.read(screenReaderProvider)[_url]?.phase == ScreenPhase.reading,
      );
      await c.read(aiOffProvider.notifier).set(true);
      ocrGate.complete();
      await reading;
      expect((await store.read(_url))!.lines, isNotEmpty);
      // Asked for while it is stopped, a clip is read all the same.
      await store.remove(_url);
      await c.read(screenReaderProvider.notifier).read(local);
      expect(await store.read(_url), isNotNull);
    });

    test('stopping it while it reads keeps nothing', () async {
      ocrGate = Completer();
      final c = make(item: local);
      final reading = c.read(screenReaderProvider.notifier).read(local);
      await until(
        () => c.read(screenReaderProvider)[_url]?.phase == ScreenPhase.reading,
      );
      c.read(screenReaderProvider.notifier).cancel(_url);
      ocrGate.complete();
      await reading;
      expect(await store.read(_url), isNull);
      expect(c.read(screenReaderProvider), isEmpty);
    });
  });

  test('screen lines play through: each until the next', () {
    final segments = screenSegments(
      ScreenText(
        canonicalUrl: _url,
        readAt: DateTime.utc(2026),
        lines: const [
          ScreenLine(Duration(seconds: 2), 'A'),
          ScreenLine(Duration(seconds: 9), 'B'),
        ],
      ),
    );
    expect(segments.first.end, const Duration(seconds: 9));
    expect(segments.last.end, const Duration(seconds: 12));
  });

  group('in the transcript tab', () {
    Widget host(
      Widget child, {
      Map<String, ScreenJob>? jobs,
      ScreenText? read,
    }) {
      final store = ScreenTextStore(Directory('${dir.path}/s'));
      if (read != null) store.write(read);
      return ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          screenStoreProvider.overrideWithValue(store),
          if (jobs != null)
            screenReaderProvider.overrideWith(() => _HeldReader(jobs)),
        ],
        child: MaterialApp(
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          home: Scaffold(body: Center(child: child)),
        ),
      );
    }

    testWidgets('it offers to read the screen', (tester) async {
      await tester.pumpWidget(host(const ScreenAction(canonicalUrl: _url)));
      expect(find.text('Read what is written on screen'), findsOneWidget);
    });

    testWidgets('a reading under way shows its share and a stop', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const ScreenAction(canonicalUrl: _url),
          jobs: {_url: const ScreenJob(ScreenPhase.reading, percent: 40)},
        ),
      );
      expect(find.text('Reading the screen · 40%'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('a failure says why and offers to try again', (tester) async {
      await tester.pumpWidget(
        host(
          const ScreenAction(canonicalUrl: _url),
          jobs: {
            _url: const ScreenJob(
              ScreenPhase.failed,
              failure: ScreenFailure.languages,
            ),
          },
        ),
      );
      expect(find.textContaining('No reading language'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('both texts: what was said first, the screen one tap away', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 400,
            height: 300,
            child: SaidOrShown(said: Text('spoken'), shown: Text('shown')),
          ),
        ),
      );
      expect(find.text('spoken'), findsOneWidget);
      await tester.tap(find.text('Screen'));
      await tester.pump();
      expect(find.text('shown'), findsOneWidget);
    });
  });

  group('the On-screen text page', () {
    ShellHarness harness({
      bool on = true,
      Set<String> installed = const {'ar', 'en'},
    }) => ShellHarness(
      library: const [],
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        installedVersionProvider.overrideWith((ref) async => '0.1.0'),
        channelsProvider.overrideWith((ref) async => const ChannelsState([])),
        playlistsProvider.overrideWith((ref) async => const []),
        initialScreenOnProvider.overrideWithValue(on),
        ocrLanguagesProvider.overrideWithValue(() async => installed),
      ],
    );

    Future<void> go(WidgetTester tester) async =>
        GoRouter.of(tester.element(find.byType(EmberSidebar)))
            .go('/settings/screen');

    testWidgets('fits every window, text size and language', (tester) async {
      await expectNoOverflow(tester, () => harness().app(), then: go);
      await expectNoOverflow(
        tester,
        () => harness(installed: const {'en'}).app(),
        then: go,
      );
    });

    testWidgets('a missing Arabic reader is said to an Arabic reader when '
        'turned on', (tester) async {
      ShellHarness.useArabic(tester);
      await tester.pumpWidget(harness(installed: const {'en'}).app());
      await tester.pumpAndSettle();
      await go(tester);
      await tester.pumpAndSettle();
      final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
      expect(find.text(l.desktopScreenArabicMissing), findsOneWidget);
    });

    testWidgets('**the guard**: nobody else is warned about Arabic; the '
        'list of readers still says it is not installed', (tester) async {
      await tester.pumpWidget(harness(installed: const {'en'}).app());
      await tester.pumpAndSettle();
      await go(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('Arabic reader'), findsNothing);
      expect(find.text('Not installed'), findsOneWidget);
    });

    testWidgets('off, it says nothing is downloaded', (tester) async {
      await tester.pumpWidget(harness(on: false).app());
      await tester.pumpAndSettle();
      await go(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('downloads nothing'), findsOneWidget);
      expect(find.text('Reading languages installed in Windows'), findsNothing);
    });
  });
}

/// The reader, its jobs set by the test.
class _HeldReader extends ScreenReader {
  _HeldReader(this.jobs);

  final Map<String, ScreenJob> jobs;

  @override
  Map<String, ScreenJob> build() => jobs;
}
