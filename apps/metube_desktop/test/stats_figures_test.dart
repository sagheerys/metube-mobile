import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/features/stats/stats_bars.dart';
import 'package:mt_ui/mt_ui.dart';

/// The library's figures in rows.
void main() {
  Future<List<double>> rowsOf(WidgetTester tester, int count) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            // Room for five side by side, as on the page at 960.
            child: SizedBox(
              width: 850,
              child: StatsFigures(
                figures: [
                  for (var i = 0; i < count; i++)
                    StatsTile(value: '$i', label: 'figure $i'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return [
      for (final e in find.byType(StatsTile).evaluate())
        tester.getTopLeft(find.byWidget(e.widget)).dy,
    ];
  }

  testWidgets('**the guard**: six figures where five fit make two rows of '
      'three, none alone on a row', (tester) async {
    final tops = await rowsOf(tester, 6);
    final rows = <double, int>{};
    for (final y in tops) {
      rows[y] = (rows[y] ?? 0) + 1;
    }
    expect(rows.values.toList(), [3, 3]);
  });

  testWidgets('five figures where five fit stay on one row', (tester) async {
    final tops = await rowsOf(tester, 5);
    expect(tops.toSet(), hasLength(1));
  });
}
