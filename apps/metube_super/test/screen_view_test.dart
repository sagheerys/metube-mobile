import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/hear_data.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/screen/screen_data.dart';
import 'package:metube_super/features/screen/screen_entry.dart';
import 'package:metube_super/features/screen/screen_send.dart';
import 'package:metube_super/features/screen/screen_send_flow.dart';
import 'package:metube_super/features/screen/screen_settings.dart';
import 'package:metube_super/features/screen/screen_view.dart';
import 'package:metube_super/features/transcripts/transcript_sheet.dart';
import 'package:mt_ai/mt_ai.dart' show AiKey, AiSecret, SeenFrame;
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _reel = 'https://www.instagram.com/reel/skill0001';

final _read = ScreenText(
  canonicalUrl: _reel,
  readAt: DateTime(2026, 12, 1),
  lines: const [
    ScreenLine(Duration.zero, 'Comment SKILL and I will send it'),
    ScreenLine(Duration(seconds: 4), 'github.com/anthropics/skills'),
    ScreenLine(
      Duration(seconds: 6),
      'npx skills add anthropics/frontend-design',
    ),
    ScreenLine(
      Duration(seconds: 9),
      'You are a senior designer. Build a landing page with a bold hero,',
    ),
    ScreenLine(
      Duration(seconds: 9),
      'two columns of features and one call to action at the end.',
    ),
  ],
);

/// The reading jobs, as the test sets them.
class _Jobs extends ScreenJobs {
  _Jobs(this.jobs);
  final Map<String, ScreenJob> jobs;
  @override
  Map<String, ScreenJob> build() => jobs;
}

/// One grey pixel, a picture the test can draw.
const _pixel = <int>[
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  0,
  0,
  0,
  0,
  58,
  126,
  155,
  85,
  0,
  0,
  0,
  10,
  73,
  68,
  65,
  84,
  120,
  156,
  99,
  104,
  0,
  0,
  0,
  130,
  0,
  129,
  119,
  205,
  114,
  182,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
];

/// Jobs whose sending only asks the user, with two pictures.
class _AskingJobs extends _Jobs {
  _AskingJobs() : super(const {});
  @override
  Future<void> see(
    LibraryItem item,
    Future<bool> Function(List<SeenFrame> frames) confirm,
  ) async {
    await confirm([
      (at: Duration.zero, jpeg: _pixel),
      (at: const Duration(seconds: 2), jpeg: _pixel),
    ]);
  }
}

/// Jobs that show their progress, as the real ones do, before asking: the
/// tab's contents give way to it while the user is asked.
class _ProgressThenAsk extends _Jobs {
  _ProgressThenAsk() : super(const {});
  var asked = 0;
  @override
  Future<void> see(
    LibraryItem item,
    Future<bool> Function(List<SeenFrame> frames) confirm,
  ) async {
    state = {item.canonicalUrl: const ScreenJob(done: 1, total: 2)};
    // Taking the frames takes a while: the view has shown the progress
    // by the time the user is asked.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    asked++;
    if (await confirm([(at: Duration.zero, jpeg: _pixel)])) return;
    state = const {};
  }
}

/// The Gemini key "Hear and translate" uses, as the test sets it.
class _Key extends HearKeyController {
  _Key(this.key);
  final HearKey? key;
  @override
  Future<HearKey?> build() async => key;
}

final _gemini = HearKey(
  AiKey(
    'generativelanguage.googleapis.com',
    AiSecret('AIzaTest0000aaaa1111bbbb2222'),
  ),
  'gemini-3.8-flash',
);

/// What a reel's screen holds, on the phone: the links, commands, prompt
/// and skills it shows, and every line; the reading under way, why it
/// failed; and where reading is offered.
void main() {
  Widget host(
    Widget child, {
    ScreenText? read,
    Map<String, ScreenJob> jobs = const {},
    bool on = true,
    bool send = false,
    ScreenJobs Function()? makeJobs,
    HearKey? hearKey,
    Locale? locale = const Locale('en'),
    Brightness brightness = Brightness.light,
  }) {
    final prefs = MemoryKeyValueStore();
    if (on) prefs.setBool(ScreenOn.key, true);
    if (send) prefs.setBool(ScreenSendOn.key, true);
    return ProviderScope(
      overrides: [
        keyValueStoreProvider.overrideWithValue(prefs),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/screen_view.log'),
        ),
        screenTextForProvider.overrideWith((ref, url) async => read),
        screenJobsProvider.overrideWith(makeJobs ?? () => _Jobs(jobs)),
        hearKeyProvider.overrideWith(() => _Key(hearKey)),
        libraryItemsProvider.overrideWith(
          (ref) async => const [
            LibraryItem(canonicalUrl: _reel, title: 'A skill for Claude'),
          ],
        ),
      ],
      child: MaterialApp(
        theme: mtTheme(MTVariant.superApp, brightness),
        locale: locale,
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
  }

  MTLocalizations l10n(WidgetTester tester) =>
      MTLocalizations.of(tester.element(find.byType(Scaffold)));

  testWidgets('**the guard**: what the screen holds comes first, by kind, '
      'then every line; a line plays the clip from its second', (tester) async {
    final played = <Duration>[];
    await tester.pumpWidget(
      host(
        ScreenView(url: _reel, onMoment: played.add),
        read: _read,
      ),
    );
    await tester.pumpAndSettle();
    final l = l10n(tester);
    expect(find.text(l.screenFound), findsOneWidget);
    expect(find.text(mtMetaLine([l.screenLinks, '1'])), findsOneWidget);
    expect(find.text(mtMetaLine([l.screenCommands, '1'])), findsOneWidget);
    expect(find.text(l.screenCopyPrompt), findsOneWidget);
    expect(find.text(mtMetaLine([l.screenSkills, '2'])), findsOneWidget);
    expect(find.text('github.com/anthropics/skills'), findsOneWidget);
    // The same link again among every line written, further down.
    await tester.scrollUntilVisible(find.text(l.screenAll), 200);
    // The line, a tap target of its own, not the link found above it.
    final line = find.widgetWithText(InkWell, 'github.com/anthropics/skills');
    await tester.scrollUntilVisible(line, 200);
    await tester.tap(line);
    expect(played, [const Duration(seconds: 4)]);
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
        ScreenView(url: _reel, onMoment: (_) {}),
        read: _read,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((w) => w is MTIcon && w.icon == MTIcons.external),
      findsNothing,
    );
    final row = find.ancestor(
      of: find.text('github.com/anthropics/skills').first,
      matching: find.byType(Row),
    );
    final copy = find.descendant(
      of: row.first,
      matching: find.byType(IconButton),
    );
    expect(copy, findsOneWidget);
    await tester.tap(copy);
    await tester.pump();
    expect(copied, 'github.com/anthropics/skills');
    expect(find.text(l10n(tester).copiedToClipboard), findsOneWidget);
  });

  testWidgets('**the guard**: a reading that came out poor can be read '
      'again from the foot of the tab', (tester) async {
    await tester.pumpWidget(
      host(
        ScreenView(url: _reel, onMoment: (_) {}),
        read: _read,
      ),
    );
    await tester.pumpAndSettle();
    final again = find.text(l10n(tester).screenReadAgain);
    await tester.scrollUntilVisible(again, 200);
    await tester.tap(again);
    await tester.pumpAndSettle();
    // Asked again: here, with no store, it ends in a named failure.
    expect(find.text(l10n(tester).retry), findsOneWidget);
  });

  testWidgets('a reading under way shows its share and a stop', (tester) async {
    await tester.pumpWidget(
      host(
        ScreenView(url: _reel, onMoment: (_) {}),
        jobs: {_reel: const ScreenJob(done: 4, total: 10)},
      ),
    );
    await tester.pump();
    final l = l10n(tester);
    expect(find.text(l.desktopScreenBusyPercent(40)), findsOneWidget);
    expect(find.text(l.cancel), findsOneWidget);
  });

  testWidgets('the reader being fetched on first use says so', (tester) async {
    await tester.pumpWidget(
      host(
        ScreenView(url: _reel, onMoment: (_) {}),
        jobs: {_reel: const ScreenJob()},
      ),
    );
    await tester.pump();
    expect(find.text(l10n(tester).screenPreparing), findsOneWidget);
  });

  testWidgets('**the guard**: a failure says why, in the phone\'s words, '
      'and offers to try again', (tester) async {
    await tester.pumpWidget(
      host(
        ScreenView(url: _reel, onMoment: (_) {}),
        jobs: {_reel: const ScreenJob(failure: ScreenFailure.missing)},
      ),
    );
    await tester.pumpAndSettle();
    final l = l10n(tester);
    expect(find.text(l.screenFailedMissing), findsOneWidget);
    expect(find.text(l.retry), findsOneWidget);
  });

  testWidgets('a screen with no Latin writing says so', (tester) async {
    await tester.pumpWidget(
      host(
        ScreenView(url: _reel, onMoment: (_) {}),
        read: ScreenText(
          canonicalUrl: _reel,
          readAt: DateTime(2026, 12, 1),
          lines: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n(tester).screenNoneLatin), findsOneWidget);
  });

  group('the clip menu', () {
    Widget menu({ScreenText? read, bool on = true}) => host(
      Builder(
        builder: (context) => ScreenMenuTile(
          item: const LibraryItem(canonicalUrl: _reel, title: 'Reel'),
          host: context,
        ),
      ),
      read: read,
      on: on,
    );

    testWidgets('**the guard**: with reading off and nothing read, no '
        'row', (tester) async {
      await tester.pumpWidget(menu(on: false));
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('on, it offers to read', (tester) async {
      await tester.pumpWidget(menu());
      await tester.pumpAndSettle();
      expect(find.text(l10n(tester).desktopScreenGo), findsOneWidget);
    });

    testWidgets('once read, it opens what was found, though reading was '
        'turned off since', (tester) async {
      await tester.pumpWidget(menu(read: _read, on: false));
      await tester.pumpAndSettle();
      expect(find.text(l10n(tester).screenFound), findsOneWidget);
    });
  });

  group('sending to Gemini', () {
    Future<List<String>> startAndAnswer(WidgetTester tester, String tap) async {
      await tester.pumpWidget(
        host(
          const SizedBox(),
          on: false,
          send: true,
          hearKey: _gemini,
          makeJobs: _AskingJobs.new,
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(SizedBox));
      final app = ProviderScope.containerOf(context, listen: false);
      await app.read(screenSendOnProvider.future);
      await app.read(hearKeyProvider.future);
      final said = <String>[];
      unawaited(
        startScreen(
          context,
          app,
          const LibraryItem(canonicalUrl: _reel, title: 'Reel'),
          onSent: () => said.add('sent'),
        ).then((here) => said.add(here ? 'here' : 'away')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n(tester).screenSendTitle), findsOneWidget);
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      return said;
    }

    testWidgets('**the guard**: once the pictures are sent, the sheet is '
        'told to open, though the reading began elsewhere', (tester) async {
      final said = await startAndAnswer(tester, 'Send');
      expect(said, containsAll(['away', 'sent']));
    });

    testWidgets('put off at the last word, no sheet is asked for', (
      tester,
    ) async {
      final said = await startAndAnswer(tester, 'Cancel');
      expect(said, ['away']);
    });

    testWidgets('**the guard**: read again from the foot of the tab, the '
        'pictures are still offered once its progress has replaced the '
        'button pressed', (tester) async {
      final jobs = _ProgressThenAsk();
      await tester.pumpWidget(
        host(
          ScreenView(url: _reel, onMoment: (_) {}),
          read: _read,
          on: false,
          send: true,
          hearKey: _gemini,
          makeJobs: () => jobs,
        ),
      );
      await tester.pumpAndSettle();
      // The switches are not loaded first: the tab never shows them.
      final again = find.text(l10n(tester).screenReadAgain);
      await tester.scrollUntilVisible(again, 200);
      await tester.tap(again);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(jobs.asked, 1);
      expect(find.text(l10n(tester).screenSendTitle), findsOneWidget);
    });

    testWidgets('**the guard**: the count is said in words that agree with '
        'it, in Arabic too', (tester) async {
      await tester.pumpWidget(
        host(const SizedBox(), locale: const Locale('ar')),
      );
      await tester.pumpAndSettle();
      final l = l10n(tester);
      expect(l.screenSendBody(1, '1100'), contains('صورة واحدة'));
      expect(l.screenSendBody(2, '1400'), contains('صورتان'));
      expect(l.screenSendBody(4, '1900'), contains('4 صور '));
      expect(l.screenSendBody(12, '4000'), contains('12 صورة'));
      expect(l.screenSendBody(4, '1900'), isNot(contains('آلاف')));
    });
  });

  group('the transcript sheet', () {
    final spoken = Transcript(
      canonicalUrl: _reel,
      language: 'en',
      source: Transcript.captions,
      fetchedAt: DateTime(2026, 12, 1),
      segments: const [
        TranscriptSegment(
          start: Duration.zero,
          end: Duration(seconds: 2),
          text: 'what was said',
        ),
      ],
    );
    Widget sheet({required bool screen}) => host(
      TranscriptSheet(
        title: 'Reel',
        query: '',
        transcripts: [spoken],
        onMoment: (_) {},
        onClose: () {},
        screen: screen,
      ),
      read: _read,
    );

    testWidgets('**the guard**: a read screen is a tab beside the '
        'transcript, and opens what was found', (tester) async {
      await tester.pumpWidget(sheet(screen: true));
      await tester.pumpAndSettle();
      final l = l10n(tester);
      await tester.tap(find.text(l.screenTab));
      await tester.pumpAndSettle();
      expect(find.text(l.screenCopyPrompt), findsOneWidget);
      expect(find.text('github.com/anthropics/skills'), findsWidgets);
    });

    testWidgets('where the sheet does not ask for it, no tab', (tester) async {
      await tester.pumpWidget(sheet(screen: false));
      await tester.pumpAndSettle();
      expect(find.text(l10n(tester).screenTab), findsNothing);
    });
  });

  testWidgets('**the guard**: the screen sheet opens over the whole app, '
      'not under the floating button of a page', (tester) async {
    final root = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          screenTextForProvider.overrideWith((ref, url) async => _read),
          screenJobsProvider.overrideWith(() => _Jobs(const {})),
        ],
        child: MaterialApp(
          navigatorKey: root,
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          // A tab's own navigator, as the library has.
          home: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (page) => Scaffold(
                body: TextButton(
                  onPressed: () => showScreenSheet(
                    page,
                    const LibraryItem(canonicalUrl: _reel, title: 'Reel'),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(
      Navigator.of(tester.element(find.byType(ScreenView))),
      root.currentState,
    );
  });

  testWidgets('the switch turns reading on, and is off at first', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const SingleChildScrollView(child: ScreenSettings()), on: false),
    );
    await tester.pumpAndSettle();
    final tile = find.byType(SwitchListTile).first;
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
  });

  testWidgets('**the guard**: sending to Gemini cannot be turned on '
      'without its key, and says so', (tester) async {
    await tester.pumpWidget(
      host(const SingleChildScrollView(child: ScreenSettings()), on: false),
    );
    await tester.pumpAndSettle();
    final send = find.byType(SwitchListTile).last;
    expect(tester.widget<SwitchListTile>(send).onChanged, isNull);
    expect(find.textContaining(l10n(tester).screenSendNoKey), findsOneWidget);
  });

  testWidgets('with the key, sending to Gemini turns on', (tester) async {
    await tester.pumpWidget(
      host(
        const SingleChildScrollView(child: ScreenSettings()),
        on: false,
        hearKey: _gemini,
      ),
    );
    await tester.pumpAndSettle();
    final send = find.byType(SwitchListTile).last;
    expect(tester.widget<SwitchListTile>(send).value, isFalse);
    expect(find.textContaining(l10n(tester).screenSendNoKey), findsNothing);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(send).value, isTrue);
  });

  testWidgets('**the guard**: a screen Gemini read says so at its foot, '
      'not that the phone read it', (tester) async {
    await tester.pumpWidget(
      host(
        ScreenView(url: _reel, onMoment: (_) {}),
        read: ScreenText(
          canonicalUrl: _reel,
          readAt: DateTime(2026, 12, 1),
          lines: _read.lines,
          by: 'Gemini',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final foot = find.textContaining(l10n(tester).screenNotSaid);
    await tester.scrollUntilVisible(foot, 200);
    final said = tester.widget<Text>(foot).data!;
    expect(said, contains('Gemini'));
    expect(said, isNot(contains(l10n(tester).screenSourcePhone('Dec 1'))));
  });

  testWidgets('fits every phone and tablet, text size, language and theme', (
    tester,
  ) async {
    for (final (locale, brightness) in const [
      (Locale('en'), Brightness.light),
      (Locale('ar'), Brightness.dark),
    ]) {
      await expectNoOverflow(
        tester,
        () => host(
          ScreenView(url: _reel, onMoment: (_) {}),
          read: _read,
          locale: locale,
          brightness: brightness,
        ),
      );
      await expectNoOverflow(
        tester,
        () => host(
          ScreenView(url: _reel, onMoment: (_) {}),
          jobs: {_reel: const ScreenJob(failure: ScreenFailure.noSource)},
          locale: locale,
          brightness: brightness,
        ),
      );
      await expectNoOverflow(
        tester,
        () => host(
          const SingleChildScrollView(child: ScreenSettings()),
          locale: locale,
          brightness: brightness,
        ),
      );
    }
  });
}
