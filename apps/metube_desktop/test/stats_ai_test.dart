import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/batch_plan.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/screen/screen_data.dart';
import 'package:metube_desktop/features/ai/batch/batch_dialog.dart';
import 'package:metube_desktop/features/clip/auto_tags_section.dart';
import 'package:metube_desktop/features/library/library_page.dart';
import 'package:metube_desktop/features/library/library_state.dart';
import 'package:metube_desktop/features/settings/provider/provider_usage.dart';
import 'package:metube_desktop/features/stats/stats_bars.dart';
import 'package:metube_desktop/features/stats/stats_page.dart';
import 'package:metube_desktop/features/stats/stats_tags.dart';
import 'package:metube_desktop/features/stats/stats_usage.dart';
import 'package:metube_desktop/router.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart' show PlaybackPositionStore;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'support/shell_harness.dart';
import 'support/stats_ai_fixtures.dart';

Future<ShellHarness> _open(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Size window = const Size(1440, 900),
  Future<void> Function(ShellHarness h)? before,
}) async {
  ShellHarness.useWindow(tester, window);
  final h = ShellHarness(
    library: statsItems,
    server: ServerConfig(baseUrl: 'http://nas:8081'),
    overrides: overrides,
  );
  await before?.call(h);
  await tester.pumpWidget(h.app());
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel('Statistics'));
  await tester.pumpAndSettle();
  expect(find.byType(StatsPage), findsOneWidget);
  return h;
}

void main() {
  testWidgets('**the guard**: the AI column only with a provider and AI on: '
      'what AI made, the month, and a sixth figure', (tester) async {
    await _open(tester, overrides: statsWithAi(StatsPlans()));
    expect(find.text('AI in your library'), findsOneWidget);
    expect(find.text('Summarized'), findsOneWidget);
    expect(find.text('1 of 4'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('AI features, if you want them'), findsNothing);
    // Translations by language; the AI's tags; nothing read off a screen.
    expect(find.text(mtMetaLine(['1 clip', 'العربية 1'])), findsOneWidget);
    expect(find.text('1 tagged · 3 untagged'), findsOneWidget);
    expect(find.text('Tag the rest'), findsOneWidget);
    expect(find.text('No clips yet'), findsOneWidget);
  });

  testWidgets('**the guard**: screen text counts only clips in this '
      'library, not every reading kept on the computer', (tester) async {
    final dir = Directory.systemTemp.createTempSync('stats_screen');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = ScreenTextStore(dir);
    await tester.runAsync(() async {
      for (final url in [
        statsUrl(statsA),
        'https://youtu.be/gonegonegon',
        'https://another.server/clip',
      ]) {
        await store.write(
          ScreenText(
            canonicalUrl: url,
            readAt: DateTime(2026, 12, 3),
            lines: const [ScreenLine(Duration.zero, 'github.com/x/y')],
          ),
        );
      }
    });
    await _open(
      tester,
      overrides: [
        ...statsWithAi(StatsPlans()),
        screenStoreProvider.overrideWithValue(store),
      ],
    );
    // The folder is read from the disk, outside the test's clock.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }
    final row = find.ancestor(
      of: find.text('On-screen text'),
      matching: find.byType(Column),
    );
    expect(
      find.descendant(of: row.first, matching: find.text('1 clip')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row.first, matching: find.text('3 clips')),
      findsNothing,
    );
  });

  testWidgets('**the guard**: without a provider, one quiet offer and the '
      'five figures of today', (tester) async {
    await _open(tester);
    expect(find.text('AI features, if you want them'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add a key'), findsOneWidget);
    expect(find.text('Summarized'), findsNothing);
    expect(find.byType(StatsTile), findsNWidgets(5));
    expect(find.text('This month'), findsNothing);
    expect(find.text('Summarize the rest'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Add a key'));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(EmberSidebar)));
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      EmberSettingsPane.provider.route,
    );
  });

  testWidgets('**the guard**: with "stop all AI" on, the page says AI is '
      'off and offers nothing, even with a provider set up', (tester) async {
    await _open(
      tester,
      overrides: [
        ...statsWithAi(StatsPlans()),
        initialAiOffProvider.overrideWithValue(true),
      ],
    );
    expect(find.text('AI is off'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('Summarized'), findsNothing);
    expect(find.byType(StatsTile), findsNWidgets(5));
    expect(find.text('This month'), findsNothing);
    expect(find.text('Summarize the rest'), findsNothing);
    // The tags stay: what was made before is kept.
    expect(find.byType(StatsTopTags), findsOneWidget);
  });

  testWidgets('**the guard**: "summarize the rest" says the batch\'s cost '
      'and opens its dialog for the whole library', (tester) async {
    final plans = StatsPlans();
    await _open(tester, overrides: statsWithAi(plans));
    // 21,500 tokens in the plan, said in thousands rounded up.
    expect(
      find.text(
        mtMetaLine(['1 of 4 clips', 'about 22 thousand tokens for the rest']),
      ),
      findsOneWidget,
    );
    plans.asked.clear();
    final link = find.text('Summarize the rest');
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(BatchDialog), findsOneWidget);
    expect(plans.asked, [(BatchTask.summary, 4, 'library')]);
  });

  testWidgets('**the guard**: top tags count the user\'s and the AI\'s, mark '
      'the AI\'s dashed, and open the library through the tag', (tester) async {
    await _open(tester, overrides: statsWithAi(StatsPlans()));
    final chips = tester
        .widgetList<StatsTagChip>(find.byType(StatsTagChip))
        .map((c) => c.tag)
        .toList();
    expect(chips, [
      (name: 'Coffee', count: 2, auto: false),
      (name: 'Woodwork', count: 1, auto: true),
    ]);
    final dashed = find.descendant(
      of: find.byType(StatsTagChip),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is AutoTagEdge,
      ),
    );
    expect(dashed, findsOneWidget);
    final coffee = find.byWidgetPredicate(
      (w) => w is StatsTagChip && w.tag.name == 'Coffee',
    );
    await tester.ensureVisible(coffee);
    await tester.tap(coffee);
    await tester.pumpAndSettle();
    expect(find.byType(LibraryPage), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LibraryPage)),
    );
    expect(container.read(libraryViewProvider).tags, {'Coffee'});
  });

  testWidgets('**the guard**: "not finished" lists the clips left partway, '
      'the latest first, and not one played to its end', (tester) async {
    await _open(
      tester,
      before: (h) async {
        Future<void> play(String id, Duration at, DateTime when) =>
            PlaybackPositionStore(
              store: h.store,
              mutex: PrefsMutex(),
              clock: () => when,
            ).save(statsUrl(id), at, duration: const Duration(minutes: 30));
        await play(
          'ccccccccccc',
          const Duration(minutes: 9),
          DateTime(2026, 11, 1),
        );
        await play(
          'bbbbbbbbbbb',
          const Duration(minutes: 2, seconds: 14),
          DateTime(2026, 11, 2),
        );
        // Played to its end: its point is cleared.
        await play(
          'aaaaaaaaaaa',
          const Duration(minutes: 29, seconds: 55),
          DateTime(2026, 11, 3),
        );
      },
    );
    final card = find.ancestor(
      of: find.text('Not finished'),
      matching: find.byType(StatsSuggestion),
    );
    expect(card, findsOneWidget);
    final titles = tester
        .widgetList<Text>(
          find.descendant(of: card, matching: find.byType(Text)),
        )
        .map((t) => t.data)
        .where((t) => t != null && t.startsWith('Clip '))
        .toList();
    expect(titles, ['Clip bbbbbbbbbbb', 'Clip ccccccccccc']);
    expect(
      find.descendant(
        of: card,
        matching: find.text(
          mtMetaLine(['2 clips', 'last at ${mtLtrRun('2:14')}']),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('**the guard**: the month\'s bar is the ledger\'s tasks, '
      'largest first, with the cap', (tester) async {
    await _open(tester, overrides: statsWithAi(StatsPlans()));
    final usage = find.byType(StatsUsage);
    expect(
      find.descendant(
        of: usage,
        matching: find.text(
          mtMetaLine([
            '${groupedTokens(41200)} of ${groupedTokens(500000)} tokens',
          ]),
        ),
      ),
      findsOneWidget,
    );
    final shares = tester
        .widgetList<Expanded>(
          find.descendant(
            of: usage,
            matching: find.ancestor(
              of: find.byType(ColoredBox),
              matching: find.byType(Expanded),
            ),
          ),
        )
        .map((e) => e.flex)
        .toList();
    expect(shares, [30900, 10300]);
    // Drawn, not only laid out: each part fills the bar's height (in the
    // real window they once drew at zero and the bar showed empty).
    for (final part in tester.widgetList<Expanded>(
      find.descendant(of: usage, matching: find.byType(Expanded)),
    )) {
      final box = find.descendant(
        of: find.byWidget(part),
        matching: find.byType(ColoredBox),
      );
      if (box.evaluate().isEmpty) continue;
      expect(tester.getSize(box.first).height, greaterThan(0));
    }
    expect(
      find.descendant(
        of: usage,
        matching: find.text('Summary ${mtLtrRun('75%')}'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: usage,
        matching: find.text('Translation ${mtLtrRun('25%')}'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('every control of the AI column has a name', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, overrides: statsWithAi(StatsPlans()));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  for (final (window, wide) in [
    (const Size(1440, 900), true),
    (const Size(960, 600), false),
  ]) {
    testWidgets(
      '**the guard**: at ${window.width.toInt()} the content is '
      '${wide ? 'the first column, AI the second' : 'below AI, one column'}',
      (tester) async {
        await _open(
          tester,
          overrides: statsWithAi(StatsPlans()),
          window: window,
        );
        final site = tester.getTopLeft(find.text('By site'));
        final month = tester.getTopLeft(find.text('By month added'));
        final ai = tester.getTopLeft(find.text('AI in your library'));
        final look = tester.getTopLeft(find.text('Worth a look'));
        if (wide) {
          expect(ai.dy, site.dy, reason: 'side by side');
          expect(ai.dx, greaterThan(site.dx));
          expect(month.dx, site.dx, reason: 'site, channel, month together');
        } else {
          expect(ai.dx, site.dx, reason: 'one column');
          expect(ai.dy, lessThan(site.dy), reason: 'AI first');
        }
        expect(look.dy, greaterThan(month.dy));
      },
    );
  }
}
