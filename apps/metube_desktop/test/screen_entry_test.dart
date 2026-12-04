import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/screen/screen_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/clip/text_source_menu.dart';
import 'package:metube_desktop/shell/panel/transcript_view.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show PlaylistItem;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart' show FakePlayer;

const _url = 'https://www.youtube.com/watch?v=slides00000';

final _spoken = Transcript(
  canonicalUrl: _url,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 30),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 2),
      text: 'what was said',
    ),
  ],
);

/// Reading the screen of a clip that already has its speech written down:
/// offered in the source menu, and followed in the screen's tab.
void main() {
  late Directory dir;
  late TranscriptStore transcripts;
  late ScreenTextStore screens;
  late List<String> asked;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_screen_entry_');
    transcripts = TranscriptStore(Directory('${dir.path}/t'));
    screens = ScreenTextStore(Directory('${dir.path}/s'));
    asked = [];
  });
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // A read still under way may hold a file; the folder is the
      // system's temporary one.
    }
  });

  Widget host(
    Widget child, {
    bool on = true,
    Map<String, ScreenJob>? jobs,
    Locale? locale = const Locale('en'),
    double width = 480,
    bool fromMemory = false,
    ScreenText? screen,
  }) => ProviderScope(
    overrides: [
      keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
      transcriptStoreProvider.overrideWithValue(transcripts),
      screenStoreProvider.overrideWithValue(screens),
      apiClientProvider.overrideWithValue(null),
      initialScreenOnProvider.overrideWithValue(on),
      // Read from memory under the layout matrix: every frame there must
      // settle, and real file reads would keep it waiting.
      if (fromMemory) ...[
        transcriptForProvider.overrideWith((ref, key) async => _spoken),
        screenTextForProvider.overrideWith((ref, url) async => screen),
      ],
      screenReaderProvider.overrideWith(
        () => _AskedReader(asked, jobs ?? const {}),
      ),
      libraryItemsProvider.overrideWith(
        (ref) async => const [
          LibraryItem(
            canonicalUrl: _url,
            title: 'Slides talk',
            onServer: true,
            serverFilename: 'talk.mp4',
          ),
        ],
      ),
    ],
    child: MTDesktopApp(
      child: MaterialApp(
        theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
        locale: locale,
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(width: width, height: 640, child: child),
        ),
      ),
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  MTLocalizations l10n(WidgetTester tester) =>
      MTLocalizations.of(tester.element(find.byType(Scaffold)));

  group('the source menu', () {
    testWidgets('**the guard**: a clip with speech offers to read its '
        'screen, and picking it starts the reading and says so', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(Center(child: TextSourceButton(shown: _spoken))),
      );
      await settle(tester);
      final l = l10n(tester);
      await tester.tap(find.byType(TextSourceButton));
      await settle(tester);
      expect(find.text(l.desktopScreenGo), findsOneWidget);
      await tester.tap(find.text(l.desktopScreenGo));
      await settle(tester);
      expect(asked, [_url]);
      expect(find.text(l.desktopScreenStarted), findsOneWidget);
    });

    testWidgets('a screen read before, even with nothing found, is not '
        'offered again', (tester) async {
      await tester.runAsync(
        () => screens.write(
          ScreenText(canonicalUrl: _url, readAt: DateTime(2026), lines: []),
        ),
      );
      await tester.pumpWidget(
        host(Center(child: TextSourceButton(shown: _spoken))),
      );
      await settle(tester);
      await tester.tap(find.byType(TextSourceButton));
      await settle(tester);
      expect(find.text(l10n(tester).desktopScreenGo), findsNothing);
    });

    testWidgets('with reading off it is still offered, since its page '
        'turns it on with one switch', (tester) async {
      await tester.pumpWidget(
        host(Center(child: TextSourceButton(shown: _spoken)), on: false),
      );
      await settle(tester);
      await tester.tap(find.byType(TextSourceButton));
      await settle(tester);
      expect(find.text(l10n(tester).desktopScreenGo), findsOneWidget);
      expect(asked, isEmpty);
    });
  });

  /// A reel that shows its skill: the repository, the command, and a
  /// caption that names it.
  final skillReel = ScreenText(
    canonicalUrl: _url,
    readAt: DateTime(2026, 12, 1),
    lines: const [
      ScreenLine(Duration(seconds: 3), 'Claude Code'),
      ScreenLine(Duration(seconds: 6), '9 lemomo-ai / lemo-opuscar'),
      ScreenLine(Duration(seconds: 6), 'install this skill'),
      ScreenLine(
        Duration(seconds: 11),
        'npx skills add lemomo-ai/lemo-opuscar',
      ),
    ],
  );

  /// A reel that shows a bare link to a page.
  final linkReel = ScreenText(
    canonicalUrl: _url,
    readAt: DateTime(2026, 12, 1),
    lines: const [ScreenLine(Duration(seconds: 2), 'free-prompts.io/claim')],
  );

  group('what the screen holds, in the side panel', () {
    const item = PlaylistItem(canonicalUrl: _url, title: 'Slides talk');

    testWidgets('**the guard**: the screen tab shows the repository, the '
        'command and the skill above every line, and offers to read it '
        'again', (tester) async {
      await tester.pumpWidget(
        host(
          TranscriptView(item: item, player: FakePlayer()),
          fromMemory: true,
          screen: skillReel,
        ),
      );
      await settle(tester);
      final l = l10n(tester);
      await tester.tap(find.text(l.desktopScreenShown));
      await settle(tester);
      expect(find.text(l.screenFound), findsOneWidget);
      expect(find.text('lemomo-ai/lemo-opuscar'), findsOneWidget);
      // A command, a skill (it names one), and a line written.
      expect(
        find.text('npx skills add lemomo-ai/lemo-opuscar'),
        findsNWidgets(3),
      );
      expect(find.text(mtMetaLine([l.screenSkills, '2'])), findsOneWidget);
      await tester.scrollUntilVisible(find.text(l.screenReadAgain), 200);
      await tester.tap(find.text(l.screenReadAgain));
      await settle(tester);
      expect(asked, [_url]);
    });

    testWidgets('**the guard**: a link read off the screen is copied, never '
        'opened, since it came from a video someone else made', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        host(
          TranscriptView(item: item, player: FakePlayer()),
          fromMemory: true,
          screen: linkReel,
        ),
      );
      await settle(tester);
      final l = l10n(tester);
      await tester.tap(find.text(l.desktopScreenShown));
      await settle(tester);
      expect(find.text(mtMetaLine([l.screenLinks, '1'])), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is MTIcon && w.icon == MTIcons.external,
        ),
        findsNothing,
      );
      final row = find.ancestor(
        of: find.text('free-prompts.io/claim').first,
        matching: find.byType(Row),
      );
      final copy = find.descendant(
        of: row.first,
        matching: find.byType(IconButton),
      );
      expect(copy, findsOneWidget);
      await tester.tap(copy);
      await tester.pump();
      expect(copied, 'free-prompts.io/claim');
      expect(find.text(l.copiedToClipboard), findsOneWidget);
      await settle(tester);
    });

    testWidgets('fits a narrow panel at every window, text size and '
        'language', (tester) async {
      await expectNoOverflow(
        tester,
        () => host(
          TranscriptView(item: item, player: FakePlayer()),
          fromMemory: true,
          screen: skillReel,
          locale: null,
          width: 320,
        ),
        then: (tester) async {
          final tab = find.byWidgetPredicate(
            (w) => w is Text && (w.data == 'Screen' || w.data == 'الشاشة'),
          );
          if (tab.evaluate().isNotEmpty) {
            await tester.tap(tab.first);
            await tester.pumpAndSettle();
          }
        },
      );
    });
  });

  group('the transcript tab', () {
    const item = PlaylistItem(canonicalUrl: _url, title: 'Slides talk');

    testWidgets('**the guard**: a reading under way opens the screen tab '
        'with its share, beside what was said', (tester) async {
      await tester.runAsync(() => transcripts.write(_spoken));
      await tester.pumpWidget(
        host(
          TranscriptView(item: item, player: FakePlayer()),
          jobs: {_url: const ScreenJob(ScreenPhase.reading, percent: 40)},
        ),
      );
      await settle(tester);
      final l = l10n(tester);
      expect(find.text(l.desktopScreenBusyPercent(40)), findsOneWidget);
      await tester.tap(find.text(l.desktopScreenSaid));
      await tester.pump();
      expect(find.textContaining('what was said'), findsWidgets);
    });

    testWidgets('fits a narrow panel at every window, text size and '
        'language, reading and failed', (tester) async {
      for (final job in const [
        ScreenJob(ScreenPhase.reading, percent: 40),
        ScreenJob(ScreenPhase.failed, failure: ScreenFailure.languages),
      ]) {
        await expectNoOverflow(
          tester,
          () => host(
            TranscriptView(item: item, player: FakePlayer()),
            jobs: {_url: job},
            locale: null,
            width: 320,
            fromMemory: true,
          ),
        );
      }
    });

    testWidgets('never asked for: only what was said, no switch', (
      tester,
    ) async {
      await tester.runAsync(() => transcripts.write(_spoken));
      await tester.pumpWidget(
        host(TranscriptView(item: item, player: FakePlayer())),
      );
      await settle(tester);
      expect(find.text(l10n(tester).desktopScreenShown), findsNothing);
    });
  });
}

/// The reader, its jobs set by the test, noting each clip asked for.
class _AskedReader extends ScreenReader {
  _AskedReader(this.asked, this.jobs);

  final List<String> asked;
  final Map<String, ScreenJob> jobs;

  @override
  Map<String, ScreenJob> build() => jobs;

  @override
  Future<void> read(LibraryItem item) async => asked.add(item.canonicalUrl);
}
