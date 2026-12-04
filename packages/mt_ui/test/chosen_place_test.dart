import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// **The guard**: the chosen place's outline fills, with a short pulse as it
/// does, in the phone's bar and the tablet's rail alike; a place left goes back
/// to its outline. Without it both would show the same glyph either way, and
/// only the pill would say which place was chosen.
void main() {
  const items = [
    MTNavItem(
      icon: MTIcons.downloadOutline,
      selectedIcon: MTIcons.download,
      label: 'أ',
    ),
    MTNavItem(icon: MTIcons.queue, selectedIcon: MTIcons.queueFill, label: 'ب'),
    MTNavItem(
      icon: MTIcons.settings,
      selectedIcon: MTIcons.settingsFill,
      label: 'ج',
    ),
  ];

  Future<void> pump(
    WidgetTester tester,
    int index, {
    Size size = const Size(411, 914),
    bool still = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: mtTheme(MTVariant.lite, Brightness.light),
        home: MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: still),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MTAdaptiveScaffold(
              items: items,
              selectedIndex: index,
              onSelected: (_) {},
              body: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  Finder glyph(MTIconData icon) =>
      find.byWidgetPredicate((w) => w is MTIcon && w.icon == icon);

  void expectChosen(int index) {
    for (final (i, item) in items.indexed) {
      final chosen = i == index;
      expect(
        glyph(item.selectedIcon),
        chosen ? findsOneWidget : findsNothing,
        reason: '${item.selectedIcon.name} with $index chosen',
      );
      expect(
        glyph(item.icon),
        chosen ? findsNothing : findsOneWidget,
        reason: '${item.icon.name} with $index chosen',
      );
    }
  }

  /// The scale of the pulse around [icon]: the pulse's own transition, not
  /// the icon swap's inside it.
  double pulseAround(WidgetTester tester, MTIconData icon) => tester
      .widget<ScaleTransition>(
        find
            .descendant(
              of: find
                  .ancestor(
                    of: glyph(icon),
                    matching: find.byType(MTChosenPulse),
                  )
                  .first,
              matching: find.byType(ScaleTransition),
            )
            .first,
      )
      .scale
      .value;

  for (final (shape, size) in [
    ('phone', const Size(411, 914)),
    ('tablet upright', const Size(600, 960)),
    ('tablet on its side', const Size(948, 544)),
  ]) {
    testWidgets('on a $shape the chosen place is filled, the others outlines', (
      tester,
    ) async {
      await pump(tester, 0, size: size);
      await tester.pumpAndSettle();
      expectChosen(0);
      await pump(tester, 1, size: size);
      await tester.pumpAndSettle();
      expectChosen(1);
      await pump(tester, 2, size: size);
      await tester.pumpAndSettle();
      expectChosen(2);
    });

    testWidgets('on a $shape the newly chosen icon pulses, then rests', (
      tester,
    ) async {
      await pump(tester, 0, size: size);
      await tester.pumpAndSettle();
      expect(pulseAround(tester, MTIcons.download), 1.0);
      await pump(tester, 1, size: size);
      await tester.pump(const Duration(milliseconds: 40));
      expect(pulseAround(tester, MTIcons.queueFill), isNot(1.0));
      await tester.pumpAndSettle();
      expect(pulseAround(tester, MTIcons.queueFill), 1.0);
    });

    testWidgets('on a $shape, with animations removed, it fills still', (
      tester,
    ) async {
      await pump(tester, 0, size: size, still: true);
      await tester.pumpAndSettle();
      await pump(tester, 1, size: size, still: true);
      await tester.pump(const Duration(milliseconds: 40));
      expect(pulseAround(tester, MTIcons.queueFill), 1.0);
      await tester.pumpAndSettle();
      expectChosen(1);
    });
  }

  testWidgets('the phone bar and the rail really are the two shapes tested', (
    tester,
  ) async {
    await pump(tester, 0);
    expect(find.byType(MTBottomBar), findsOneWidget);
    await pump(tester, 0, size: const Size(948, 544));
    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
