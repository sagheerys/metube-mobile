import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_super/features/settings/about_screen.dart';
import 'package:metube_super/features/settings/discover_lines.dart';
import 'package:metube_super/features/settings/discover_screen.dart';
import 'package:metube_super/features/settings/settings_sections.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'device_matrix.dart';

/// "Discover MeTube Super": what it lists and where it leads.
void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'MeTube Super',
      packageName: 'com.yasir.metubesuper',
      version: '2.8.0',
      buildNumber: '17',
      buildSignature: '',
    ),
  );

  Widget host(Widget home, {Locale locale = const Locale('ar')}) => MaterialApp(
    theme: mtTheme(MTVariant.superApp, Brightness.light),
    locale: locale,
    localizationsDelegates: MTLocalizations.localizationsDelegates,
    supportedLocales: MTLocalizations.supportedLocales,
    home: home,
  );

  for (final code in ['en', 'ar']) {
    test('**the guard**: the AI features lead the list, and every "Try '
        'it" opens a page that exists ($code)', () async {
      final l = await MTLocalizations.delegate.load(Locale(code));
      final groups = discoverGroups(l);
      final (title, lines) = groups.first;
      expect(title, l.settingsGroupAi);
      expect(
        [for (final line in lines) line.title],
        [
          l.aiTaskSummary,
          l.aiTaskQuestions,
          l.aiTaskTranslation,
          l.aiTaskTags,
          l.aiProviderTitle,
          l.hearGroup,
          l.desktopScreenTitle,
        ],
      );
      final panes = {for (final pane in SettingsPane.values) pane.route};
      const under = {'translation', 'autoTags'};
      for (final line in groups.expand((g) => g.$2)) {
        expect(line.line.trim(), isNotEmpty, reason: line.title);
        final route = line.route;
        if (route == null) continue;
        final known =
            panes.contains(route) ||
            under.any(
              (page) => route == '${SettingsPane.provider.route}/$page',
            );
        expect(known, isTrue, reason: '${line.title} -> $route');
      }
    });
  }

  testWidgets('fits every phone and tablet, text size and both languages', (
    tester,
  ) async {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      await expectNoOverflow(
        tester,
        () => host(const DiscoverScreen(), locale: locale),
      );
    }
  });

  testWidgets('**the guard**: About opens it', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 2600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const AboutScreen()));
    await tester.pumpAndSettle();
    final l = tester.element(find.byType(AboutScreen)).mtl;
    await tester.tap(find.text(l.mobileDiscover));
    await tester.pumpAndSettle();
    expect(find.byType(DiscoverScreen), findsOneWidget);
    expect(find.text(l.settingsGroupAi), findsOneWidget);
  });

  testWidgets('**the guard**: "Try it" closes the screen and opens the '
      'feature\'s page', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 5000);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => DiscoverScreen.open(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/settings/:pane',
          builder: (_, state) => Text('pane ${state.pathParameters['pane']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final l = tester.element(find.byType(DiscoverScreen)).mtl;
    // The provider's own line: the fifth, and the first that opens a pane.
    final tries = find.text(l.desktopDiscoverTry);
    await tester.tap(tries.at(2));
    await tester.pumpAndSettle();
    expect(find.byType(DiscoverScreen), findsNothing);
    expect(find.text('pane provider'), findsOneWidget);
  });
}
