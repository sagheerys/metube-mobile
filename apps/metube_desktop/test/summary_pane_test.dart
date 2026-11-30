import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/summary_wishes.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/settings/provider/summary_pane.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';

void main() {
  late MemoryKeyValueStore store;

  setUp(() => store = MemoryKeyValueStore());

  Widget host() => ProviderScope(
    overrides: [keyValueStoreProvider.overrideWithValue(store)],
    child: MTDesktopApp(
      child: MaterialApp(
        theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: const Scaffold(body: SingleChildScrollView(child: SummaryPane())),
      ),
    ),
  );

  testWidgets('**the guard**: names typed to keep as written are kept on '
      'this computer, apart from the instructions', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.text('Names kept as written'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'RAG, Claude Code');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    expect(
      await tester.runAsync(() => store.getString(SummaryWishes.termsKey)),
      'RAG, Claude Code',
    );
    expect(
      await tester.runAsync(() => store.getString(SummaryWishes.extraKey)),
      isNull,
    );
  });

  testWidgets('names written earlier fill the field when the page opens', (
    tester,
  ) async {
    await store.setString(SummaryWishes.termsKey, 'Transformer');
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.text('Transformer'), findsOneWidget);
  });

  testWidgets('the page fits every window, text size and language', (
    tester,
  ) async {
    await expectNoOverflow(tester, host);
  });
}
