import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// The dot on a place's icon (an update waiting behind Settings), in the
/// phone's bar and the tablet's rail alike.
void main() {
  const waiting = 'Version 9.9.9 is available';

  List<MTNavItem> items({String? dot}) => [
    const MTNavItem(
      icon: MTIcons.library,
      selectedIcon: MTIcons.libraryFill,
      label: 'Library',
    ),
    const MTNavItem(
      icon: MTIcons.queue,
      selectedIcon: MTIcons.queueFill,
      label: 'Playlists',
    ),
    MTNavItem(
      icon: MTIcons.settings,
      selectedIcon: MTIcons.settingsFill,
      label: 'Settings',
      dot: dot,
    ),
  ];

  const phone = Size(411, 914);
  const tablet = Size(948, 544);

  Widget shell({
    required String? dot,
    int index = 0,
    Size size = phone,
    MTVariant variant = MTVariant.superApp,
    Brightness brightness = Brightness.light,
    TextDirection dir = TextDirection.ltr,
    double textScale = 1,
  }) => MaterialApp(
    theme: mtTheme(variant, brightness),
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: dir,
        child: MTAdaptiveScaffold(
          items: items(dot: dot),
          selectedIndex: index,
          onSelected: (_) {},
          body: const SizedBox.expand(),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester, Widget app, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  Finder glyph(MTIconData icon) =>
      find.byWidgetPredicate((w) => w is MTIcon && w.icon == icon);

  /// The dot over [icon], if it shows one.
  Finder dotOver(MTIconData icon) => find.descendant(
    of: find.ancestor(of: glyph(icon), matching: find.byType(MTNavDot)),
    matching: find.byKey(MTNavDot.dotKey),
  );

  Color dotColor(WidgetTester tester, MTIconData icon) =>
      ((tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: dotOver(icon),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration)
              as ShapeDecoration)
          .color!;

  for (final (name, size) in [('bar', phone), ('rail', tablet)]) {
    testWidgets('**the guard**: in the $name a place with something waiting '
        'shows a dot on its icon, and no other place does', (tester) async {
      await pump(tester, shell(dot: waiting, size: size), size);
      expect(dotOver(MTIcons.settings), findsOneWidget);
      expect(dotOver(MTIcons.libraryFill), findsNothing);
      expect(dotOver(MTIcons.queue), findsNothing);
      // Small, and at the icon's own corner: on it, not beside it.
      expect(tester.getSize(dotOver(MTIcons.settings)), const Size.square(7));
      final icon = tester.getRect(glyph(MTIcons.settings));
      final dot = tester.getRect(dotOver(MTIcons.settings));
      expect(icon.contains(dot.center), isTrue);
      expect(dot.top, icon.top);
      expect(dot.right, icon.right);

      await pump(tester, shell(dot: null, size: size), size);
      expect(dotOver(MTIcons.settings), findsNothing);
    });

    testWidgets('**the guard**: in the $name the dot stays on the filled '
        'face of the chosen place too', (tester) async {
      await pump(tester, shell(dot: waiting, index: 2, size: size), size);
      expect(dotOver(MTIcons.settingsFill), findsOneWidget);
      expect(glyph(MTIcons.settings), findsNothing);
    });

    testWidgets('**the guard**: in the $name a screen reader hears what '
        'waits, as the place\'s value', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, shell(dot: waiting, size: size), size);
      final place = tester.getSemantics(
        find.bySemanticsLabel(RegExp('Settings')).first,
      );
      expect(place.label, contains('Settings'));
      expect(place.value, waiting);

      await pump(tester, shell(dot: null, size: size), size);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(RegExp('Settings')).first)
            .value,
        isEmpty,
      );
      handle.dispose();
    });

    testWidgets('**the guard**: in the $name the dot coming or going leaves '
        'the chosen icon as it is, without pulsing it again', (tester) async {
      await pump(tester, shell(dot: null, index: 2, size: size), size);
      final pulse = find.ancestor(
        of: glyph(MTIcons.settingsFill),
        matching: find.byType(MTChosenPulse),
      );
      final before = tester.state(pulse);
      await tester.pumpWidget(shell(dot: waiting, index: 2, size: size));
      // Mid-pulse the icon would be off its size.
      await tester.pump(MTChosenPulse.duration ~/ 3);
      expect(tester.state(pulse), same(before));
      final scale = tester.widget<ScaleTransition>(
        find
            .descendant(of: pulse, matching: find.byType(ScaleTransition))
            .first,
      );
      expect(scale.scale.value, 1);
      await tester.pumpAndSettle();
    });
  }

  testWidgets('**the guard**: the dot stands outside the pulse, so choosing '
      'the place moves the icon and not the dot', (tester) async {
    await pump(tester, shell(dot: waiting, index: 2), phone);
    expect(
      find.ancestor(
        of: find.byType(MTChosenPulse),
        matching: find.byType(MTNavDot),
      ),
      findsNWidgets(3),
    );
    expect(
      find.descendant(
        of: find.byType(MTChosenPulse),
        matching: find.byKey(MTNavDot.dotKey),
      ),
      findsNothing,
    );
  });

  testWidgets('**the guard**: the dot is each app\'s own accent, by day and '
      'by night, never a colour written down', (tester) async {
    for (final variant in MTVariant.values) {
      for (final brightness in Brightness.values) {
        await pump(
          tester,
          shell(dot: waiting, variant: variant, brightness: brightness),
          phone,
        );
        final palette = MTThemeX.of(tester.element(find.byType(MTBottomBar)))
            .palette;
        expect(
          dotColor(tester, MTIcons.settings),
          palette.accent,
          reason: '$variant, $brightness',
        );
      }
    }
    // Two apps, two accents: the same dot must not look alike in both.
    expect(
      mtTheme(
        MTVariant.lite,
        Brightness.light,
      ).extension<MTThemeX>()!.palette.accent,
      isNot(
        mtTheme(
          MTVariant.superApp,
          Brightness.light,
        ).extension<MTThemeX>()!.palette.accent,
      ),
    );
  });

  testWidgets('the dot overflows nothing on a small phone or a tablet, at '
      'any text size, either way round', (tester) async {
    for (final size in const [Size(320, 534), phone, Size(593, 900), tablet]) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final dir in TextDirection.values) {
          for (final index in const [0, 2]) {
            await pump(
              tester,
              shell(
                dot: waiting,
                index: index,
                size: size,
                dir: dir,
                textScale: scale,
              ),
              size,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '$size, x$scale, $dir, place $index',
            );
          }
        }
      }
    }
  });
}
