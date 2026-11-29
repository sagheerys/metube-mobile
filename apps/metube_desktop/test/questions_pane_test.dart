import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/ask_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/settings/provider/questions_pane.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';

void main() {
  late MemoryKeyValueStore store;

  setUp(() => store = MemoryKeyValueStore());

  Widget host({String? model = 'deepseek-flash'}) => ProviderScope(
    overrides: [
      keyValueStoreProvider.overrideWithValue(store),
      askModelProvider.overrideWithValue(model),
    ],
    child: MTDesktopApp(
      child: MaterialApp(
        theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(child: QuestionsPane()),
        ),
      ),
    ),
  );

  testWidgets('the defaults: on, six steps and twenty thousand tokens; no '
      'switch to keep conversations before they can be kept', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.text('6 steps'), findsOneWidget);
    expect(find.textContaining('20 thousand'), findsOneWidget);
    final switches = tester
        .widgetList<MTSwitch>(find.byType(MTSwitch))
        .toList();
    expect(switches.map((s) => s.value), [true]);
  });

  testWidgets('**the guard**: a limit chosen from its menu is kept on this '
      'computer', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 steps').last);
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => store.getInt('ember_ask_steps')), 10);
    expect(find.text('10 steps'), findsOneWidget);
  });

  testWidgets('with AI off or no model, the model line says how to get '
      'one', (tester) async {
    await tester.pumpWidget(host(model: null));
    await tester.pumpAndSettle();
    final l = MTLocalizations.of(tester.element(find.byType(QuestionsPane)));
    expect(find.text(l.askNoModel), findsOneWidget);
  });

  testWidgets('the page fits every window, text size and language', (
    tester,
  ) async {
    await expectNoOverflow(tester, host);
  });
}
