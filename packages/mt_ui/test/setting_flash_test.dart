import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

void main() {
  tearDown(() => MTSettingFlash.wanted.value = null);

  Widget host({bool second = true}) => MaterialApp(
    theme: mtTheme(MTVariant.superApp, Brightness.light),
    home: Scaffold(
      // As the settings pages hold their rows: the page is the list's one
      // child, so a row far down is built and can be brought into view.
      body: ListView(
        children: [
          Column(
            children: [
              for (var i = 0; i < 30; i++)
                SizedBox(height: 80, child: Text('Row $i')),
              if (second)
                const MTSettingFlash(
                  id: 'ai.key',
                  child: SizedBox(height: 80, child: Text('Key')),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  bool lit(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(MTSettingFlash),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    return ((box.decoration as BoxDecoration).color?.a ?? 0) > 0;
  }

  testWidgets('**the guard**: a row asked for before its page is built '
      'comes into view lit, then goes back to how it looks', (tester) async {
    MTSettingFlash.request('ai.key');
    await tester.pumpWidget(host());
    await tester.pump();
    await tester.pump(MTMotion.medium);
    await tester.pump(MTMotion.fast);
    expect(find.text('Key').hitTestable(), findsOneWidget);
    expect(lit(tester), isTrue);
    expect(MTSettingFlash.wanted.value, isNull);

    await tester.pump(MTMotion.found + MTMotion.reveal * 2);
    await tester.pumpAndSettle();
    expect(lit(tester), isFalse);
  });

  testWidgets('a row on show lights when asked for, and another does not', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    MTSettingFlash.request('ai.other');
    await tester.pump(MTMotion.medium);
    expect(lit(tester), isFalse);
    expect(MTSettingFlash.wanted.value, 'ai.other');

    MTSettingFlash.request('ai.key');
    await tester.pump();
    await tester.pump(MTMotion.medium);
    expect(lit(tester), isTrue);
  });
}
