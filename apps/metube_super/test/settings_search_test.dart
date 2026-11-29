import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/auto_tags_screen.dart';
import 'package:metube_super/features/ai/provider_parts.dart';
import 'package:metube_super/features/ai/questions_screen.dart';
import 'package:metube_super/features/ai/summary_screen.dart';
import 'package:metube_super/features/ai/translate_screen.dart';
import 'package:metube_super/features/settings/search/settings_index.dart';
import 'package:metube_super/features/settings/search/settings_search_view.dart';
import 'package:metube_super/features/settings/search/settings_state.dart';
import 'package:metube_super/features/settings/settings_hub.dart';
import 'package:metube_super/features/settings/settings_page.dart';
import 'package:metube_super/features/settings/settings_screen.dart';
import 'package:metube_super/features/settings/settings_sections.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/settings/widgets/settings_fields.dart';
import 'package:metube_super/features/transcripts/manage/manage_screen.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

/// Rows that show only with something to show (cookies on the server, a
/// daily limit set, machine-made transcripts): not looked for on their
/// page, though the index keeps them.
const _onlyWithData = {
  'cookies.delete',
  'ai.daily',
  'trm.machine',
  'subs.notify',
  // Only on a phone that can hear by itself.
  'hear.phone',
  // Only once something was sent.
  'priv.sent',
};

/// The kinds of row a settings page is made of: each must carry a mark.
bool _isRow(Widget w) =>
    w is ProviderRow ||
    w is SwitchListTile ||
    w is SettingsNavTile ||
    w is SegmentedButton ||
    w is DropdownMenu ||
    w.runtimeType.toString() == '_SwitchTile';

void main() {
  tearDown(() {
    MTSettingFlash.wanted.value = null;
    SettingsSubPage.wanted.value = null;
  });

  late ProviderContainer container;

  Widget host() {
    container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(const SuperSettings()),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_find.log'),
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (_, _) => const SettingsScreen(),
          routes: [
            for (final pane in SettingsPane.values)
              GoRoute(
                path: pane.name,
                builder: (_, _) => SettingsPage(pane),
                routes: [
                  if (pane == SettingsPane.provider) ...[
                    GoRoute(
                      path: 'autoTags',
                      builder: (_, _) => const AutoTagsScreen(),
                    ),
                    GoRoute(
                      path: 'translation',
                      builder: (_, _) => const TranslateScreen(),
                    ),
                    GoRoute(
                      path: 'summary',
                      builder: (_, _) => const SummaryScreen(),
                    ),
                    GoRoute(
                      path: 'questions',
                      builder: (_, _) => const QuestionsScreen(),
                    ),
                  ],
                  if (pane == SettingsPane.transcripts)
                    GoRoute(
                      path: 'manage',
                      builder: (_, _) => const TranscriptsManageScreen(),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        theme: mtTheme(MTVariant.superApp, Brightness.light),
      ),
    );
  }

  Future<void> at(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
  }

  BuildContext screen(WidgetTester tester) =>
      tester.element(find.byType(SettingsScreen));

  testWidgets('**the guard**: every row on every settings page is in the '
      'index, and every setting the index shows is on its page', (
    tester,
  ) async {
    // Tall, so every row of a long page is built.
    await at(tester, const Size(411, 4000));
    final l = screen(tester).mtl;
    final index = superSettings(l, container.read(superSettingsStateProvider));
    final places = {
      for (final s in index) settingRoute(s),
      for (final p in SettingsPane.values) p.route,
    };
    final router = GoRouter.of(screen(tester));
    for (final route in places) {
      router.go(route);
      // Some pages keep a spinner going while they wait for the server
      // the test has none of; their rows are built by now.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final unmarked = [
        for (final e in find.byWidgetPredicate(_isRow).evaluate())
          if (e.findAncestorWidgetOfExactType<MTSettingFlash>() == null)
            e.widget.toStringShort(),
      ];
      expect(unmarked, isEmpty, reason: 'rows with no mark on $route');
      final shown = {
        for (final w in tester.widgetList<MTSettingFlash>(
          find.byType(MTSettingFlash),
        ))
          w.id,
      }..remove(MTSettingFlash.unlisted);
      final here = [
        for (final s in index)
          if (settingRoute(s) == route) s,
      ];
      expect(
        shown.difference({for (final s in here) s.entry.id}),
        isEmpty,
        reason: 'marked on $route but not in the index for it',
      );
      final expected = {
        for (final s in here)
          if (s.entry.hidden == null) s.entry.id,
      }.difference(_onlyWithData);
      expect(
        expected.difference(shown),
        isEmpty,
        reason: 'in the index for $route but not on it',
      );
    }
  });

  /// Whether the row marked [id] wears the search's light: the soft
  /// accent on the box the mark puts around it.
  bool lit(WidgetTester tester, String id) {
    final flash = find.byWidgetPredicate(
      (w) => w is MTSettingFlash && w.id == id,
    );
    if (flash.evaluate().isEmpty) return false;
    final soft = MTThemeX.of(tester.element(flash)).palette.accentSoft;
    final c =
        (tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: flash,
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration)
            .color;
    bool near(double a, double b) => (a - b).abs() < 0.02;
    return c != null &&
        c.a > 0.5 &&
        near(c.r, soft.r) &&
        near(c.g, soft.g) &&
        near(c.b, soft.b);
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField).first, query);
    await tester.pumpAndSettle();
  }

  /// The page's route comes in first, then its row lights.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(MTMotion.medium);
    await tester.pump(MTMotion.medium);
    await tester.pump(MTMotion.medium);
  }

  testWidgets('**the guard**: a setting is found by another word, and its '
      'page opens with it lit', (tester) async {
    await at(tester, const Size(411, 914));
    await search(tester, 'wifi');
    expect(find.text('Download over Wi-Fi only'), findsOneWidget);
    expect(find.text('Matches: wifi'), findsOneWidget);
    expect(find.text('Settings › App › Downloads'), findsNothing);
    await tester.tap(find.text('Download over Wi-Fi only'));
    await settle(tester);
    expect(find.byType(DownloadFields), findsOneWidget);
    expect(lit(tester, 'dl.wifi'), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('a hidden setting says why, and opens on what shows it', (
    tester,
  ) async {
    await at(tester, const Size(411, 914));
    await search(tester, 'notif');
    expect(find.text('Shows once a provider is added'), findsWidgets);
    await tester.tap(find.text('Processing notifications'));
    await settle(tester);
    expect(lit(tester, 'ai.add'), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('no setting by that word offers words to try, which search', (
    tester,
  ) async {
    await at(tester, const Size(411, 914));
    await search(tester, 'bluetooth');
    expect(find.text('No setting by that word'), findsOneWidget);
    await tester.tap(find.widgetWithText(ActionChip, 'quality'));
    await tester.pumpAndSettle();
    expect(find.text('Default video quality'), findsOneWidget);
  });

  testWidgets('on a tablet held sideways the results take the list\'s '
      'place and a page inside a pane opens beside them', (tester) async {
    await at(tester, const Size(1280, 800));
    expect(find.byType(SettingsHub), findsOneWidget);
    await search(tester, 'terms');
    await tester.tap(find.text('Terms never translated'));
    await settle(tester);
    expect(find.byType(TranslateScreen), findsOneWidget);
    expect(find.byType(SettingsHub), findsOneWidget);
    expect(lit(tester, 'tx.terms'), isTrue);
    await tester.pumpAndSettle();
  });

  for (final query in ['key', 'bluetooth']) {
    testWidgets('the results for "$query" fit every phone, tablet and text '
        'size', (tester) async {
      await expectNoOverflow(
        tester,
        () => ProviderScope(
          overrides: [
            keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
            secretStoreProvider.overrideWithValue(MemorySecretStore()),
            prefsMutexProvider.overrideWithValue(PrefsMutex()),
            initialSettingsProvider.overrideWithValue(const SuperSettings()),
          ],
          child: MaterialApp(
            localizationsDelegates: MTLocalizations.localizationsDelegates,
            supportedLocales: MTLocalizations.supportedLocales,
            theme: mtTheme(MTVariant.superApp, Brightness.light),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(MTSpace.pagePad),
                children: [
                  SettingsSearchResults(
                    query: query,
                    onOpen: (_) {},
                    onSuggest: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
