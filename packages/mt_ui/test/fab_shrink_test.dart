import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// The add button folding to its icon while a list is read.
void main() {
  const label = 'Add link';

  Widget host(
    MTFabShrink shrink, {
    bool highlighted = false,
    int rows = 60,
    TextDirection direction = TextDirection.ltr,
  }) => MaterialApp(
    theme: mtTheme(MTVariant.superApp, Brightness.light),
    home: Directionality(
      textDirection: direction,
      child: Scaffold(
        floatingActionButton: MTFab(
          label: label,
          highlighted: highlighted,
          shrink: shrink,
          onPressed: () {},
        ),
        body: shrink.watch(
          Column(
            children: [
              // A sideways row, as the library's filter chips are.
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var i = 0; i < 30; i++)
                      SizedBox(width: 90, child: Text('chip $i')),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (var i = 0; i < rows; i++)
                      SizedBox(height: 70, child: Text('row $i')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> drag(WidgetTester tester, Finder what, Offset by) async {
    await tester.drag(what, by);
    await tester.pumpAndSettle();
  }

  final rows = find.byType(ListView).last;
  final chips = find.byType(ListView).first;

  testWidgets('**the guard**: reading down folds the button to its icon; '
      'going up opens it again', (tester) async {
    final shrink = MTFabShrink();
    addTearDown(shrink.dispose);
    await tester.pumpWidget(host(shrink));
    expect(find.text(label), findsOneWidget);
    final open = tester.getSize(find.byType(MTFab)).width;

    await drag(tester, rows, const Offset(0, -400));
    expect(find.text(label), findsNothing);
    expect(tester.getSize(find.byType(MTFab)).width, lessThan(open));
    // Still named, for a screen reader and a mouse held over it.
    expect(find.byTooltip(label), findsOneWidget);

    await drag(tester, rows, const Offset(0, 120));
    expect(find.text(label), findsOneWidget);
  });

  testWidgets('**the guard**: back at the top it is open, however the list '
      'got there', (tester) async {
    final shrink = MTFabShrink();
    addTearDown(shrink.dispose);
    await tester.pumpWidget(host(shrink));
    await drag(tester, rows, const Offset(0, -400));
    expect(shrink.value, isTrue);
    await tester.fling(rows, const Offset(0, 900), 4000);
    await tester.pumpAndSettle();
    expect(shrink.value, isFalse);
    expect(find.text(label), findsOneWidget);
  });

  testWidgets('a row of chips scrolled sideways does not fold it', (
    tester,
  ) async {
    final shrink = MTFabShrink();
    addTearDown(shrink.dispose);
    await tester.pumpWidget(host(shrink));
    await drag(tester, chips, const Offset(-300, 0));
    expect(shrink.value, isFalse);
    expect(find.text(label), findsOneWidget);
  });

  testWidgets('a list too short to scroll never folds it', (tester) async {
    final shrink = MTFabShrink();
    addTearDown(shrink.dispose);
    await tester.pumpWidget(host(shrink, rows: 3));
    await drag(tester, rows, const Offset(0, -300));
    expect(find.text(label), findsOneWidget);
  });

  testWidgets('**the guard**: a link waiting to be pasted keeps its words, '
      'even while reading down', (tester) async {
    final shrink = MTFabShrink();
    addTearDown(shrink.dispose);
    await tester.pumpWidget(host(shrink, highlighted: true));
    await drag(tester, rows, const Offset(0, -400));
    expect(shrink.value, isTrue);
    expect(find.text(label), findsOneWidget);
  });

  testWidgets('folded, it stays a square the thumb can hit, in both '
      'directions', (tester) async {
    for (final direction in TextDirection.values) {
      final shrink = MTFabShrink();
      await tester.pumpWidget(host(shrink, direction: direction));
      await drag(tester, rows, const Offset(0, -400));
      final size = tester.getSize(find.byType(MTFab));
      expect(size.width, greaterThanOrEqualTo(48));
      expect((size.width - size.height).abs(), lessThan(2));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      shrink.dispose();
    }
  });
}
