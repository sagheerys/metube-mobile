import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/ai/provider_limits.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

Widget _host(double used, {List<int>? raised}) => MaterialApp(
  localizationsDelegates: MTLocalizations.localizationsDelegates,
  supportedLocales: MTLocalizations.supportedLocales,
  theme: mtTheme(MTVariant.superApp, Brightness.light),
  // Inside a scrolling page, as on the provider screen.
  home: Scaffold(
    body: SingleChildScrollView(
      child: CapWarning(
        used: used,
        cap: 2000000,
        onRaise: () async => raised?.add(1),
      ),
    ),
  ),
);

MTLocalizations _l(WidgetTester tester) =>
    MTLocalizations.of(tester.element(find.byType(Scaffold)));

void main() {
  testWidgets('**the guard**: the cap is told from 80%, and at the cap with '
      'the way to raise it', (tester) async {
    await tester.pumpWidget(_host(0.5));
    final l = _l(tester);
    expect(find.text(l.aiCapNear(50)), findsNothing);
    expect(find.byType(MTWarningBox), findsNothing);
    await tester.pumpWidget(_host(0.85));
    expect(find.text(l.aiCapNear(85)), findsOneWidget);
    final raised = <int>[];
    await tester.pumpWidget(_host(1.2, raised: raised));
    expect(find.byType(MTWarningBox), findsOneWidget);
    await tester.tap(find.text(l.aiCapRaise));
    expect(raised, [1]);
  });

  testWidgets('the cap box fits every phone and text size', (tester) async {
    await expectNoOverflow(tester, () => _host(1));
  });
}
