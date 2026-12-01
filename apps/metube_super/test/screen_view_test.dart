import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/hear_data.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/screen/screen_data.dart';
import 'package:metube_super/features/screen/screen_entry.dart';
import 'package:metube_super/features/screen/screen_settings.dart';
import 'package:metube_super/features/screen/screen_view.dart';
import 'package:metube_super/features/transcripts/transcript_sheet.dart';
import 'package:mt_ai/mt_ai.dart' show AiKey, AiSecret;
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
    HearKey? hearKey,
    Locale? locale = const Locale('en'),
    Brightness brightness = Brightness.light,
  }) {
    final prefs = MemoryKeyValueStore();
    if (on) prefs.setBool(ScreenOn.key, true);
    return ProviderScope(
      overrides: [
        keyValueStoreProvider.overrideWithValue(prefs),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/screen_view.log'),
        ),
        screenTextForProvider.overrideWith((ref, url) async => read),
        screenJobsProvider.overrideWith(() => _Jobs(jobs)),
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
