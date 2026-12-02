import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/shell/shell_nav_items.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

/// **The guard**: every place in the shell is an outline that fills where
/// you are, in the bar and in the rail. The bar showed the same glyph
/// either way, so only the pill said which place was chosen.
void main() {
  final items = shellNavItems(lookupMTLocalizations(const Locale('en')));

  test('each place has a filled face apart from its outline', () {
    expect(items, hasLength(3));
    for (final item in items) {
      expect(item.selectedIcon, isNot(item.icon), reason: item.label);
    }
    expect(items.map((i) => i.icon), [
      MTIcons.library,
      MTIcons.queue,
      MTIcons.settings,
    ]);
    expect(items.map((i) => i.selectedIcon), [
      MTIcons.libraryFill,
      MTIcons.queueFill,
      MTIcons.settingsFill,
    ]);
  });

  Widget shell(int index, {TextDirection dir = TextDirection.rtl}) =>
      MaterialApp(
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        home: Directionality(
          textDirection: dir,
          child: MTAdaptiveScaffold(
            items: items,
            selectedIndex: index,
            onSelected: (_) {},
            body: const SizedBox.expand(),
          ),
        ),
      );

  Finder glyph(MTIconData icon) =>
      find.byWidgetPredicate((w) => w is MTIcon && w.icon == icon);

  for (final device in const [
    MTDevice('phone', Size(411, 914)),
    MTDevice('tablet upright', Size(600, 960)),
    MTDevice('tablet on its side', Size(948, 544)),
  ]) {
    testWidgets('on a ${device.name} the chosen place alone is filled', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = device.size;
      addTearDown(tester.view.reset);
      for (var chosen = 0; chosen < items.length; chosen++) {
        await tester.pumpWidget(shell(chosen));
        await tester.pumpAndSettle();
        for (final (i, item) in items.indexed) {
          expect(
            glyph(item.selectedIcon),
            i == chosen ? findsOneWidget : findsNothing,
            reason: '${item.label} with $chosen chosen',
          );
          expect(
            glyph(item.icon),
            i == chosen ? findsNothing : findsOneWidget,
            reason: '${item.label} with $chosen chosen',
          );
        }
      }
    });
  }

  testWidgets('the filled places fit every device and text size', (
    tester,
  ) async {
    for (final dir in TextDirection.values) {
      await expectNoOverflow(tester, () => shell(1, dir: dir));
    }
  });
}
