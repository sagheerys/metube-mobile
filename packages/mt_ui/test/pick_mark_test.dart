import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

import 'wahaj_finder.dart';

/// **The picker's mark and the card slot it sits in.** A picker adds in
/// the order ticked, so a chosen row shows its place; a row already where
/// the picker adds shows a check that is not the accent; and the mark sits
/// inside the card, so a tap anywhere on the row reaches the card's tap.
void main() {
  Widget host(Widget child, {Brightness brightness = Brightness.light}) =>
      MaterialApp(
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: mtTheme(MTVariant.superApp, brightness),
        home: Scaffold(
          body: Center(child: SizedBox(width: 480, child: child)),
        ),
      );

  testWidgets('a chosen mark shows its place in the accent, its number on '
      'the accent ink, by day and by night', (tester) async {
    for (final (brightness, palette) in [
      (Brightness.light, MTPalette.superDay),
      (Brightness.dark, MTPalette.superNight),
    ]) {
      await tester.pumpWidget(
        host(const MTPickMark(order: 12), brightness: brightness),
      );
      await tester.pumpAndSettle();
      final number = tester.widget<Text>(find.text('12'));
      expect(number.style!.color, palette.onAccent);
      final box = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect((box.decoration! as BoxDecoration).color, palette.accent);
    }
  });

  testWidgets('a mark for what is already there is a check, not the accent', (
    tester,
  ) async {
    await tester.pumpWidget(host(const MTPickMark(order: 3, already: true)));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsNothing);
    final check = tester.widget<MTIcon>(byWahaj(MTIcons.check));
    expect(check.color, isNot(MTPalette.superDay.accent));
  });

  testWidgets('an unchosen mark is an empty ring', (tester) async {
    await tester.pumpWidget(host(const MTPickMark()));
    await tester.pumpAndSettle();
    expect(find.byType(Text), findsNothing);
    expect(find.byType(MTIcon), findsNothing);
  });

  testWidgets('the number keeps to its ring at twice the text size', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: host(const Align(child: MTPickMark(order: 99))),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(MTPickMark)).width, MTPickMark.size);
  });

  testWidgets("a card's trailing widget answers the card's own tap, and the "
      'reader hears the card, not the mark', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        MTMediaCard(
          title: 'Song',
          subtitle: 'Band',
          selected: true,
          onTap: () => taps++,
          trailing: const MTPickMark(order: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MTPickMark));
    expect(taps, 1);
    final semantics = tester.getSemantics(find.byType(MTMediaCard));
    expect(semantics.label, contains('Song'));
    expect(semantics.label, isNot(contains('1')));
  });
}
