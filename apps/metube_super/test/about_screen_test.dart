import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/settings/about_screen.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'device_matrix.dart';

/// **The About screen after open-sourcing (field report 2026-09-09).**
///
/// It said "all rights reserved", named neither the licence nor the absence
/// of any affiliation with the MeTube project, and printed the build number
/// `+1` in the user's face.
void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'MeTube Super',
      packageName: 'com.yasir.metubesuper',
      version: '2.0.0',
      buildNumber: '7',
      buildSignature: '',
    ),
  );

  Widget host() => MaterialApp(
    theme: mtTheme(MTVariant.superApp, Brightness.light),
    locale: const Locale('ar'),
    localizationsDelegates: MTLocalizations.localizationsDelegates,
    supportedLocales: MTLocalizations.supportedLocales,
    home: const AboutScreen(),
  );

  /// **A tall test surface**: the `ListView` is lazy and About's last
  /// sections are not built at all at 600 points, so searching for them
  /// fails without anything being wrong with the screen.
  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 2600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
  }

  testWidgets('the version, without the build number', (tester) async {
    await open(tester);
    final l10n = tester.element(find.byType(AboutScreen)).mtl;

    expect(find.text('${l10n.version} 2.0.0'), findsOneWidget);
    // **The guard**: the text used to be `2.0.0+7`, and the build number is
    // an internal Android counter.
    expect(find.textContaining('+7'), findsNothing);
  });

  testWidgets(
    'the licence, the non-affiliation notice and the warranty disclaimer are shown',
    (tester) async {
      await open(tester);
      final l10n = tester.element(find.byType(AboutScreen)).mtl;

      expect(find.text(l10n.licensedUnder), findsOneWidget);
      expect(find.text(l10n.notAffiliated), findsOneWidget);
      expect(find.text(l10n.noWarranty), findsOneWidget);
      expect(find.text(l10n.copyright), findsOneWidget);
    },
  );

  testWidgets('the project links and what it is built on are present', (
    tester,
  ) async {
    await open(tester);

    expect(
      find.text(mtLtrRun('github.com/sagheerys/metube-mobile')),
      findsOneWidget,
    );
    expect(find.text(mtLtrRun('metube-mobile/issues')), findsOneWidget);
    expect(find.text('MeTube'), findsOneWidget);
    expect(find.text('yt-dlp'), findsOneWidget);
  });

  /// Where the letters of a line are drawn, not the box they are laid out
  /// in: a list tile gives its lines the full width, so the boxes of a
  /// title and of a link pushed to the far edge line up all the same.
  Rect inked(WidgetTester tester, Finder line) {
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: line, matching: find.byType(RichText)).first,
    );
    final length = paragraph.text.toPlainText().length;
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: length),
    );
    final local = boxes
        .map((b) => b.toRect())
        .reduce((a, b) => a.expandToInclude(b));
    return local.shift(paragraph.localToGlobal(Offset.zero));
  }

  Finder rowOf(String link) => find.ancestor(
    of: find.text(mtLtrRun(link)),
    matching: find.byType(ListTile),
  );

  testWidgets('**the guard**: in Arabic a link sits under its title, on '
      'the side of its title, not against the far edge', (tester) async {
    await open(tester);
    final l10n = lookupMTLocalizations(const Locale('ar'));
    for (final (title, link) in [
      (l10n.aboutOpenSource, 'github.com/sagheerys/metube-mobile'),
      (l10n.reportBug, 'metube-mobile/issues'),
    ]) {
      final heading = inked(
        tester,
        find.descendant(of: rowOf(link), matching: find.text(title)),
      );
      final under = inked(tester, find.text(mtLtrRun(link)));
      expect(under.right, closeTo(heading.right, 1), reason: link);
    }
  });

  testWidgets('**the guard**: each link row has an icon that says what it '
      'is, and a quieter, smaller mark for opening outside', (tester) async {
    await open(tester);
    final p = MTThemeX.of(tester.element(find.byType(AboutScreen))).palette;
    List<MTIcon> iconsOf(Finder row) => tester
        .widgetList<MTIcon>(
          find.descendant(of: row, matching: find.byType(MTIcon)),
        )
        .toList();
    MTIconData iconOf(Finder row) => iconsOf(row).first.icon;
    Finder rowTitled(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(ListTile));

    // Each icon says what its row leads to: code for the project, two
    // bubbles for its discussions, a bug for issues, a download for yt-dlp.
    expect(iconOf(rowOf('github.com/sagheerys/metube-mobile')), MTIcons.code);
    expect(iconOf(rowTitled(l10nOf(tester).aboutDiscuss)), MTIcons.discuss);
    expect(iconOf(rowOf('metube-mobile/issues')), MTIcons.bug);
    expect(iconOf(rowTitled('yt-dlp')), MTIcons.download);

    for (final row in [rowOf('metube-mobile/issues'), rowTitled('yt-dlp')]) {
      final outside = iconsOf(row).last;
      expect(outside.icon, MTIcons.external);
      expect(outside.size, 16);
      expect(outside.color, p.ink3);
    }
  });

  testWidgets("the app's own icon, not a generic symbol", (tester) async {
    await open(tester);

    final image = tester.widget<Image>(find.byType(Image).first);
    // `Image.asset` with `cacheWidth` wraps the provider in a
    // `ResizeImage`.
    final provider = image.image;
    final asset = provider is ResizeImage ? provider.imageProvider : provider;
    expect((asset as AssetImage).assetName, 'assets/icons/icon.png');
  });

  testWidgets('**device matrix**: About does not overflow', (tester) async {
    await expectNoOverflow(tester, host);
  });

  testWidgets('**the guard**: the page shows the project, not a person: no '
      "developer's name, no social account, and the copyright is the "
      "project's", (tester) async {
    await open(tester);
    final l10n = l10nOf(tester);
    expect(find.textContaining('Sagheer'), findsNothing);
    expect(find.textContaining('x.com'), findsNothing);
    expect(find.text(l10n.aboutProject), findsOneWidget);
    expect(find.text(l10n.aboutDiscuss), findsOneWidget);
    expect(l10n.copyright, contains('MeTube Mobile'));
  });
}

MTLocalizations l10nOf(WidgetTester tester) =>
    tester.element(find.byType(AboutScreen)).mtl;
