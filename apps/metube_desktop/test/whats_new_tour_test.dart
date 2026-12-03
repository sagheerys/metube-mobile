import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/settings/whats_new_tour.dart';
import 'package:metube_desktop/router.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart' as matrix;
import 'support/shell_harness.dart';

/// "What's new" as a tour of pictures in the middle of the window, for a
/// version that has cards; the notes dialog for any other version is
/// tested in settings_more_test.
class _Provider extends AiProviderController {
  _Provider({required this.ready});

  final bool ready;

  @override
  Future<AiProviderState> build() async => ready
      ? AiProviderState(
          settings: AiProviderSettings(
            templateId: 'deepseek',
            address: AiTemplates.deepSeek.address,
            addedAt: DateTime(2026, 11, 20),
          ),
          keySaved: true,
        )
      : const AiProviderState();
}

const _notes = '## Added\n- Summaries and questions, if you want them.';

void main() {
  final en = lookupMTLocalizations(const Locale('en'));

  ShellHarness harness({
    String version = '2.8.0',
    bool ready = false,
    String seen = '2.7.1',
  }) {
    final h = ShellHarness(
      library: const [],
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        installedVersionProvider.overrideWith((ref) async => version),
        offerWhatsNewProvider.overrideWithValue(true),
        aiProviderStateProvider.overrideWith(() => _Provider(ready: ready)),
        updateCheckerProvider.overrideWithValue(
          UpdateChecker(
            assetMarker: 'ember',
            fetch: (uri) async => jsonEncode({'body': _notes}),
          ),
        ),
      ],
    );
    h.store.setString(UpdatePrefs.lastSeenVersionKey, seen);
    return h;
  }

  Future<ShellHarness> start(
    WidgetTester tester, {
    String version = '2.8.0',
    bool ready = false,
    String seen = '2.7.1',
  }) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    final h = harness(version: version, ready: ready, seen: seen);
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    return h;
  }

  String title(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byType(MTTourText),
          matching: find.byType(Text),
        ),
      )
      .first
      .data!;

  Future<void> toLastCard(WidgetTester tester) async {
    while (find.text(en.next).evaluate().isNotEmpty) {
      await tester.tap(find.text(en.next));
      await tester.pumpAndSettle();
    }
  }

  String path(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .routerDelegate
          .currentConfiguration
          .uri
          .path;

  testWidgets('**the guard**: after the update to 2.8.0 the tour opens by '
      'itself, its seven cards in order, and the version is seen once', (
    tester,
  ) async {
    final h = await start(tester);
    expect(find.byType(MTTourPager), findsOneWidget);
    expect(find.text(en.whatsNewGotIt), findsNothing);
    expect(await h.store.getString(UpdatePrefs.lastSeenVersionKey), '2.8.0');
    final titles = [title(tester)];
    while (find.text(en.next).evaluate().isNotEmpty) {
      await tester.tap(find.text(en.next));
      await tester.pumpAndSettle();
      titles.add(title(tester));
    }
    expect(titles, [
      en.tourAiTitle,
      en.tourSummaryTitle,
      en.tourAskTitle,
      en.tourTranslateTitle,
      en.tourTagsTitle,
      en.tourAssistantTitle,
      en.tourKeyTitle,
    ]);
  });

  testWidgets('**the guard**: the computer says it transcribes on its own, '
      'and the pictures follow the language', (tester) async {
    for (final (locale, lang) in [
      (const Locale('ar'), 'ar'),
      (const Locale('en'), 'en'),
    ]) {
      late List<MTTourCard> cards;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              cards = emberTourFor(context, '2.8.0')!;
              return const SizedBox();
            },
          ),
        ),
      );
      final l = lookupMTLocalizations(locale);
      expect(cards[3].body, l.tourTranslateBodyComputer);
      expect(cards.map((c) => c.image), [
        for (final id in [
          'ai',
          'summary',
          'ask',
          'translate',
          'tags',
          'assistant',
          'key',
        ])
          'assets/whats_new/2.8.0/${id}_$lang.webp',
      ]);
      expect(cards.map((c) => c.isNew), [
        false,
        true,
        true,
        true,
        true,
        true,
        false,
      ]);
    }
  });

  testWidgets('**the guard**: a version without cards keeps the notes '
      'dialog', (tester) async {
    await start(tester, version: '2.7.2');
    expect(find.text("What's new in 2.7.2"), findsOneWidget);
    expect(find.text(en.whatsNewGotIt), findsOneWidget);
    expect(find.byType(MTTourPager), findsNothing);
  });

  testWidgets('**the guard**: Skip closes the tour', (tester) async {
    await start(tester);
    await tester.tap(find.text(en.tourSkip));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
  });

  testWidgets('**the guard**: Esc closes the tour', (tester) async {
    await start(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
  });

  testWidgets('**the guard**: "All changes" closes the tour and opens the '
      'notes', (tester) async {
    await start(tester);
    await toLastCard(tester);
    await tester.tap(find.text(en.tourAllChanges));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(find.text(en.whatsNewGotIt), findsOneWidget);
    expect(find.textContaining('Summaries and questions'), findsOneWidget);
  });

  testWidgets('**the guard**: "Everything Ember can do" opens Discover', (
    tester,
  ) async {
    await start(tester);
    await toLastCard(tester);
    await tester.tap(find.text(en.desktopWhatsNewAllFeatures));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(find.text(en.desktopDiscover), findsOneWidget);
  });

  testWidgets('**the guard**: with no provider, the last card adds a key on '
      'the provider page', (tester) async {
    await start(tester);
    await toLastCard(tester);
    expect(find.text(en.tourTryNow), findsNothing);
    await tester.tap(find.text(en.aiProviderAddKey));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(path(tester), EmberSettingsPane.provider.route);
  });

  testWidgets('**the guard**: with a provider set up, the last card says try '
      'it now and stays where it was', (tester) async {
    await start(tester, ready: true);
    final before = path(tester);
    await toLastCard(tester);
    expect(find.text(en.aiProviderAddKey), findsNothing);
    await tester.tap(find.text(en.tourTryNow));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(path(tester), before);
  });

  testWidgets('**the guard**: About opens the tour again for a version with '
      'cards', (tester) async {
    await start(tester, seen: '2.8.0');
    expect(find.byType(MTTourPager), findsNothing);
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go(EmberSettingsPane.about.route);
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.whatsNewThisVersion));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsOneWidget);
    expect(find.text(en.tourAiTitle), findsOneWidget);
  });

  testWidgets('**window matrix**: the tour fits every window and text size, '
      'on its first card and its last', (tester) async {
    for (final last in [false, true]) {
      await matrix.expectNoOverflow(
        tester,
        () => harness().app(),
        then: (tester) async {
          expect(find.byType(MTTourPager), findsOneWidget);
          if (!last) return;
          final rtl =
              Directionality.of(tester.element(find.byType(MTTourPager))) ==
              TextDirection.rtl;
          for (var i = 0; i < 6; i++) {
            await tester.sendKeyEvent(
              rtl
                  ? LogicalKeyboardKey.arrowLeft
                  : LogicalKeyboardKey.arrowRight,
            );
            await tester.pumpAndSettle();
          }
          expect(find.text(mtLtrRun('7 / 7')), findsOneWidget);
        },
      );
    }
  });
}
