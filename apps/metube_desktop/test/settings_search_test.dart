import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/settings/appearance_pane.dart';
import 'package:metube_desktop/features/settings/assistant/assistant_pane.dart';
import 'package:metube_desktop/features/settings/search/settings_index.dart';
import 'package:metube_desktop/features/settings/search/settings_state.dart';
import 'package:metube_desktop/features/settings/setting_line.dart';
import 'package:metube_desktop/router.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

/// Rows that show only with something to show (a user name saved, cookies
/// on the server, a daily limit set): the harness has none, so they are
/// not looked for on their page, though the index keeps them.
const _onlyWithData = {
  'server.user',
  'server.cloudflare',
  'cookies.delete',
  'ai.daily',
  'link.read',
  'trm.machine',
};

void main() {
  tearDown(() => MTSettingFlash.wanted.value = null);

  Future<ShellHarness> open(WidgetTester tester) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, Object?>{'text': ''}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final dir = Directory.systemTemp.createTempSync('ember_find_');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } on FileSystemException {
        // The log may still be held a moment; the system cleans its temp.
      }
    });
    final h = ShellHarness(
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        // The logs pane reads the log; the harness has none of its own.
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${dir.path}/log.txt'),
        ),
      ],
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    return h;
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(EmberSidebar)));

  Future<void> go(WidgetTester tester, String route) async {
    GoRouter.of(tester.element(find.byType(EmberSidebar))).go(route);
    await tester.pumpAndSettle();
  }

  testWidgets('**the guard**: every row on every settings pane is in the '
      'index, and every setting the index shows is on its pane', (
    tester,
  ) async {
    await open(tester);
    final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
    final index = emberSettings(
      l,
      container(tester).read(emberSettingsStateProvider),
    );
    for (final pane in EmberSettingsPane.values) {
      await go(tester, pane.route);
      // A row without a mark is a setting the search was not told about.
      final unmarked = [
        for (final w in tester.widgetList(
          find.byWidgetPredicate(
            (w) =>
                (w is SettingLine && w.searchId == null) ||
                (w is ChoiceGroup && w.searchId == null),
          ),
        ))
          if (w is SettingLine) w.title else (w as ChoiceGroup).title,
      ];
      expect(unmarked, isEmpty, reason: 'rows with no searchId on $pane');

      final shown = {
        for (final w in tester.widgetList<MTSettingFlash>(
          find.byType(MTSettingFlash),
        ))
          w.id,
      };
      final listed = {
        for (final s in index)
          if (s.pane == pane) s.entry.id,
      };
      expect(
        // "Stop all AI" heads the AI group in the list beside every pane.
        shown.difference(listed).difference({'ai.stopAll'}),
        isEmpty,
        reason: 'marked on $pane but not in the index for it',
      );
      final expected = {
        for (final s in index)
          if (s.pane == pane && s.entry.hidden == null) s.entry.id,
      }.difference(_onlyWithData);
      expect(
        expected.difference(shown),
        isEmpty,
        reason: 'in the index for $pane but not on it',
      );
    }
  });

  testWidgets('a pane named as its group is said once in a path', (
    tester,
  ) async {
    await open(tester);
    final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
    final url = emberSettings(
      l,
      container(tester).read(emberSettingsStateProvider),
    ).firstWhere((s) => s.entry.id == 'server.url');
    expect(url.entry.path, [l.settingsGroupServer]);
  });

  Future<void> ctrlK(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  /// Whether the row marked [id] wears the search's light: a box in the
  /// soft accent, not any box the row draws of its own (a choice's pills).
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

  testWidgets('**the guard**: the palette finds a setting by another word, '
      'and Enter opens its pane with it lit', (tester) async {
    await open(tester);
    await ctrlK(tester);
    await tester.enterText(find.byType(TextField).last, 'dark mode');
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(
      find.textContaining('Matches: dark mode', findRichText: true),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(MTMotion.medium);
    await tester.pump(MTMotion.fast);
    expect(find.byType(AppearancePane), findsOneWidget);
    expect(lit(tester, 'look.theme'), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('a setting that does not show yet says why, and opens on what '
      'shows it', (tester) async {
    await open(tester);
    await ctrlK(tester);
    await tester.enterText(find.byType(TextField).last, 'monthly cap');
    await tester.pumpAndSettle();
    expect(find.text('Shows once a provider is added'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(MTMotion.medium);
    // The provider's state is read before its page shows the heading.
    await tester.pump(MTMotion.fast);
    expect(find.byType(LinkHeading), findsWidgets);
    expect(lit(tester, 'ai.add'), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('"Find any setting" in the list of sections opens the palette', (
    tester,
  ) async {
    await open(tester);
    await go(tester, EmberSettingsPane.downloads.route);
    await tester.tap(find.text('Find any setting'));
    await tester.pumpAndSettle();
    expect(
      find.text('Search titles and what was said, or type > for commands'),
      findsOneWidget,
    );
  });

  testWidgets('the palette with settings in it fits every window, text size '
      'and language', (tester) async {
    await expectNoOverflow(
      tester,
      () =>
          ShellHarness(server: ServerConfig(baseUrl: 'http://nas:8081')).app(),
      then: (tester) async {
        await ctrlK(tester);
        // A word both languages' settings hold, so each shows its rows.
        await tester.enterText(find.byType(TextField).last, 'API');
        await tester.pumpAndSettle();
      },
    );
  });
}
