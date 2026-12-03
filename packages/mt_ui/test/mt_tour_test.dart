import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// The "what's new" tour as both apps show it: cards that turn in the
/// reading direction, Skip and Next, and the last card's ways out. Which
/// cards a version has, and what the action does, is each app's.
void main() {
  final en = lookupMTLocalizations(const Locale('en'));

  const cards = [
    MTTourCard(image: 'assets/none/a.webp', title: 'First', body: 'One'),
    MTTourCard(
      image: 'assets/none/b.webp',
      title: 'Second',
      body: 'Two',
      isNew: true,
    ),
    MTTourCard(image: 'assets/none/c.webp', title: 'Third', body: 'Three'),
  ];

  Widget app(
    Widget home, {
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
  }) => MaterialApp(
    locale: locale,
    localizationsDelegates: MTLocalizations.localizationsDelegates,
    supportedLocales: MTLocalizations.supportedLocales,
    theme: mtTheme(MTVariant.superApp, brightness),
    home: Scaffold(body: home),
  );

  Widget pager(List<String> calls, {bool wide = false, String? secondary}) =>
      MTTourPager(
        version: '2.8.0',
        cards: cards,
        primaryLabel: 'Go',
        onSkip: () => calls.add('skip'),
        onAllChanges: () => calls.add('all'),
        onPrimary: () => calls.add('primary'),
        secondaryLabel: secondary,
        onSecondary: () => calls.add('secondary'),
        wide: wide,
      );

  testWidgets('**the guard**: Next turns the cards, and only the last one '
      'offers the notes and the action', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(app(pager(calls)));
    expect(find.text("What's new in 2.8.0"), findsOneWidget);
    expect(find.text(mtLtrRun('1 / 3')), findsOneWidget);
    expect(find.text('First'), findsOneWidget);
    expect(find.text(en.tourAllChanges), findsNothing);
    expect(find.text('Go'), findsNothing);

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text(en.next));
      await tester.pumpAndSettle();
    }
    expect(find.text(mtLtrRun('3 / 3')), findsOneWidget);
    expect(find.text('Third'), findsOneWidget);
    expect(find.text(en.next), findsNothing);
    expect(find.text(en.tourSkip), findsNothing);
    await tester.tap(find.text(en.tourAllChanges));
    await tester.tap(find.text('Go'));
    expect(calls, ['all', 'primary']);
  });

  testWidgets('**the guard**: Skip leaves from the first card', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(app(pager(calls)));
    await tester.tap(find.text(en.tourSkip));
    expect(calls, ['skip']);
  });

  testWidgets('**the guard**: the second way out shows on the last card '
      'only when given', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(app(pager(calls, secondary: 'Everything')));
    expect(find.text('Everything'), findsNothing);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text(en.next));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Everything'));
    expect(calls, ['secondary']);
  });

  testWidgets('**the guard**: the sheet answers with what was chosen, and '
      'Skip closes it with no answer', (tester) async {
    late BuildContext host;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) {
            host = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    Future<MTTourChoice?> open() {
      final answer = showMTTourSheet(
        host,
        version: '2.8.0',
        cards: cards,
        primaryLabel: 'Go',
      );
      return answer;
    }

    var answer = open();
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.tourSkip));
    await tester.pumpAndSettle();
    // Closed before the answer is awaited, so a sheet that stays open
    // fails here rather than waiting for ever.
    expect(find.byType(MTTourPager), findsNothing);
    expect(await answer, isNull);

    Future<void> toLast() async {
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text(en.next));
        await tester.pumpAndSettle();
      }
    }

    answer = open();
    await tester.pumpAndSettle();
    await toLast();
    await tester.tap(find.text(en.tourAllChanges));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(await answer, MTTourChoice.allChanges);

    answer = open();
    await tester.pumpAndSettle();
    await toLast();
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(await answer, MTTourChoice.primary);
  });

  testWidgets('**the guard**: in Arabic the next card comes from the left, '
      'as the reading runs', (tester) async {
    await tester.pumpWidget(app(pager([]), locale: const Locale('ar')));
    // A swipe from left to right turns forward in Arabic...
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
    expect(find.text(mtLtrRun('2 / 3')), findsOneWidget);

    // ...and the same swipe stays on the first card in English.
    await tester.pumpWidget(
      app(
        KeyedSubtree(key: UniqueKey(), child: pager([])),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);
  });

  testWidgets('**the guard**: the arrow keys follow the reading direction', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(pager([], wide: true), locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);

    await tester.pumpWidget(
      app(KeyedSubtree(key: UniqueKey(), child: pager([], wide: true))),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('**the guard**: a picture that does not load leaves its frame '
      'empty, never an error', (tester) async {
    await tester.pumpWidget(
      app(
        const SizedBox(
          width: 200,
          height: 250,
          child: MTTourPicture(
            card: MTTourCard(
              image: 'assets/missing/nothing.webp',
              title: 't',
              body: 'b',
            ),
          ),
        ),
      ),
    );
    // The asset is read off the test's fake clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.byType(MTTourPicture), findsOneWidget);
  });

  testWidgets('**the guard**: "New" marks a new feature in the accent, and '
      'not the cards that open or close the tour', (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        app(
          KeyedSubtree(key: UniqueKey(), child: pager([])),
          brightness: brightness,
        ),
      );
      expect(find.text(en.tourNew), findsNothing);
      await tester.tap(find.text(en.next));
      await tester.pumpAndSettle();
      final tag = find.text(en.tourNew);
      expect(tag, findsOneWidget);
      final p = MTThemeX.of(tester.element(tag)).palette;
      expect(tester.widget<Text>(tag).style?.color, p.onAccent);
      final box = tester.widget<DecoratedBox>(
        find.ancestor(of: tag, matching: find.byType(DecoratedBox)).first,
      );
      expect((box.decoration as BoxDecoration).color, p.accent);
    }
  });

  testWidgets('**the guard**: the picture follows the language, any other '
      'language reading the English one', (tester) async {
    final spec = MTTourCardSpec(
      'ask',
      (l) => l.tourAskTitle,
      (l) => l.tourAskBody,
    );
    for (final (locale, file) in [
      (const Locale('ar'), 'f/ask_ar.webp'),
      (const Locale('en'), 'f/ask_en.webp'),
    ]) {
      late MTTourCard card;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) {
              card = spec.resolve(context, 'f');
              return const SizedBox();
            },
          ),
          locale: locale,
        ),
      );
      expect(card.image, file);
      expect(card.title, lookupMTLocalizations(locale).tourAskTitle);
    }
  });
}
