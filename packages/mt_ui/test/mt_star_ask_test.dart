import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

import 'wahaj_finder.dart';

/// The star question as both shapes show it: the phones' sheet and the
/// computer's corner card. When it is due is the core's to decide, and
/// where it opens is each app's.
void main() {
  final en = lookupMTLocalizations(const Locale('en'));
  final ar = lookupMTLocalizations(const Locale('ar'));

  Widget app(
    Widget home, {
    MTVariant variant = MTVariant.lite,
    Brightness brightness = Brightness.light,
    Locale locale = const Locale('en'),
  }) => MaterialApp(
    locale: locale,
    localizationsDelegates: MTLocalizations.localizationsDelegates,
    supportedLocales: MTLocalizations.supportedLocales,
    theme: mtTheme(variant, brightness),
    home: Scaffold(body: home),
  );

  testWidgets('**the guard**: the title names the app it is given, and each '
      'choice calls its own callback', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      app(
        MTStarAsk(
          appName: 'MeTube Lite',
          onStar: () => calls.add('star'),
          onIdeas: () => calls.add('ideas'),
          onLater: () => calls.add('later'),
          onNever: () => calls.add('never'),
        ),
      ),
    );
    expect(find.text('Enjoying MeTube Lite?'), findsOneWidget);
    expect(find.text(en.starAskBody), findsOneWidget);
    for (final label in [
      en.starAskStar,
      en.starAskIdeas,
      en.starAskLater,
      en.starAskNever,
    ]) {
      await tester.tap(find.text(label));
    }
    expect(calls, ['star', 'ideas', 'later', 'never']);
  });

  testWidgets('**the guard**: the sheet answers with what was chosen, and '
      '"Maybe later" is no answer', (tester) async {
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
    Future<MTStarAnswer?> answerTo(String label) async {
      final answer = showMTStarAskSheet(host, appName: 'MeTube Super');
      await tester.pumpAndSettle();
      expect(find.text('Enjoying MeTube Super?'), findsOneWidget);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.byType(MTStarAsk), findsNothing);
      return answer;
    }

    expect(await answerTo(en.starAskStar), MTStarAnswer.star);
    expect(await answerTo(en.starAskIdeas), MTStarAnswer.ideas);
    expect(await answerTo(en.starAskNever), MTStarAnswer.never);
    expect(await answerTo(en.starAskLater), isNull);
  });

  testWidgets('**the guard**: the star takes each app\'s own accent ink, day '
      'and night, and nothing is drawn in a fixed colour', (tester) async {
    for (final variant in MTVariant.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          app(
            MTStarAsk(
              appName: 'MeTube',
              onStar: () {},
              onIdeas: () {},
              onLater: () {},
              onNever: () {},
            ),
            variant: variant,
            brightness: brightness,
          ),
        );
        await tester.pumpAndSettle();
        final p = MTPalette.of(variant, brightness);
        final star = tester.widget<MTIcon>(byWahaj(MTIcons.star));
        expect(star.color, p.accentInk, reason: '$variant $brightness');
        final box = tester.widget<Material>(
          find
              .ancestor(
                of: byWahaj(MTIcons.star),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(box.color, p.cardAlt, reason: '$variant $brightness');
        final title = tester.widget<Text>(find.text('Enjoying MeTube?'));
        expect(title.style!.color, p.ink, reason: '$variant $brightness');
      }
    }
  });

  testWidgets('**the guard**: the card\'s cross puts it off, and the card '
      'builds none of Material\'s tooltips', (tester) async {
    var later = 0;
    await tester.pumpWidget(
      MTDesktopApp(
        child: app(
          Align(
            alignment: Alignment.bottomRight,
            child: SizedBox(
              width: 384,
              child: MTStarAsk(
                card: true,
                appName: 'MeTube Ember',
                onStar: () {},
                onIdeas: () {},
                onLater: () => later++,
                onNever: () {},
              ),
            ),
          ),
          variant: MTVariant.superApp,
        ),
      ),
    );
    expect(find.text('Enjoying MeTube Ember?'), findsOneWidget);
    await tester.tap(byWahaj(MTIcons.close));
    expect(later, 1);
    expect(find.byType(Tooltip), findsNothing);
    expect(find.byType(OverlayPortal), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('**the guard**: in Arabic the question names the app and '
      'reads from the right', (tester) async {
    await tester.pumpWidget(
      app(
        MTStarAsk(
          appName: 'MeTube Lite',
          onStar: () {},
          onIdeas: () {},
          onLater: () {},
          onNever: () {},
        ),
        locale: const Locale('ar'),
      ),
    );
    expect(find.text(ar.starAskTitle('MeTube Lite')), findsOneWidget);
    expect(ar.starAskTitle('MeTube Lite'), contains('MeTube Lite'));
    // The star sits where the line starts: on the right.
    final star = tester.getCenter(byWahaj(MTIcons.star));
    final label = tester.getCenter(find.text(ar.starAskStar));
    expect(star.dx, greaterThan(label.dx));
  });

  testWidgets('**the guard**: the sheet\'s last answer stays above the three '
      'navigation buttons, and the question scrolls on the smallest phone at '
      'the largest text', (tester) async {
    // The view itself says how much the buttons take: the app's own
    // MediaQuery is built from it, not from one placed above the app.
    const buttons = 48.0;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 534);
    tester.view.padding = const FakeViewPadding(bottom: buttons);
    tester.view.viewPadding = const FakeViewPadding(bottom: buttons);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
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
    expect(MediaQuery.paddingOf(host).bottom, buttons);
    final answer = showMTStarAskSheet(host, appName: 'MeTube Lite');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text(en.starAskNever),
      120,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    final last = tester.getRect(find.text(en.starAskNever));
    expect(last.bottom, lessThanOrEqualTo(534 - buttons));
    await tester.tap(find.text(en.starAskNever));
    await tester.pumpAndSettle();
    expect(await answer, MTStarAnswer.never);
  });
}
