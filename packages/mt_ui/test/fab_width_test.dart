import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// **The floating add button is a glyph** (owner's decision 2026-12-03):
/// no words on screen at any text size or language, a square that covers
/// a thumb's width of the list, and its name kept for screen readers.
void main() {
  Widget host(
    MTFab fab, {
    Size size = const Size(411, 914),
    double scale = 1.0,
    Brightness brightness = Brightness.light,
  }) => MediaQuery(
    data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, brightness),
      home: Scaffold(floatingActionButton: fab, body: const SizedBox.shrink()),
    ),
  );

  testWidgets('**the guard**: the add button shows no words, only its glyph, '
      'in a square of its own', (tester) async {
    for (final scale in [1.0, 1.3, 2.0]) {
      await tester.pumpWidget(
        host(
          MTFab(label: 'Add link', onPressed: () {}),
          scale: scale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add link'), findsNothing, reason: 'at ×$scale');
      final size = tester.getSize(find.byType(MTFab));
      expect(size, const Size(56, 56), reason: 'at ×$scale');
      final glyph = tester.widget<MTIconSwap>(find.byType(MTIconSwap));
      expect(glyph.icon, MTIcons.plus);
    }
  });

  testWidgets('**the guard**: its name is still said by a screen reader and '
      'shown to a pointer resting on it', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(host(MTFab(label: 'Add link', onPressed: () {})));
    expect(find.bySemanticsLabel('Add link'), findsOneWidget);
    expect(find.byTooltip('Add link'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('**the guard**: a link waiting to be pasted turns the glyph to '
      'paste and rings the button, still a square', (tester) async {
    await tester.pumpWidget(
      host(MTFab(label: 'Link ready', highlighted: true, onPressed: () {})),
    );
    await tester.pumpAndSettle();
    final glyph = tester.widget<MTIconSwap>(find.byType(MTIconSwap));
    expect(glyph.icon, MTIcons.paste);
    expect(tester.getSize(find.byType(MTFab)), const Size(56, 56));
    final box = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(MTFab),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final shadows = (box.decoration! as BoxDecoration).boxShadow!;
    expect(shadows.length, MTShadow.float.length + 1, reason: 'the ring');
  });

  testWidgets('**the guard**: the channel button is one glyph, the waves '
      'with their plus, in the same square as the library button', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        MTFab(
          label: 'Follow a channel',
          icon: MTIcons.subscriptionsAdd,
          onPressed: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Follow a channel'), findsNothing);
    final glyph = tester.widget<MTIconSwap>(find.byType(MTIconSwap));
    expect(glyph.icon, MTIcons.subscriptionsAdd);
    // One glyph only: two side by side read as two buttons.
    expect(
      find.descendant(of: find.byType(MTFab), matching: find.byType(MTIcon)),
      findsOneWidget,
    );
    expect(tester.getSize(find.byType(MTFab)), const Size(56, 56));
  });

  testWidgets('**the guard**: the channel glyph is drawn in the ink alone, '
      'so no part of it vanishes on the accent', (tester) async {
    expect(MTIcons.subscriptionsAdd.svg.contains('{ember}'), isFalse);
  });

  testWidgets('no overflow on the smallest phone at the largest text', (
    tester,
  ) async {
    const size = Size(320, 534);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        host(
          MTFab(
            label: 'Follow a channel',
            icon: MTIcons.subscriptionsAdd,
            onPressed: () {},
          ),
          size: size,
          scale: 2.0,
          brightness: brightness,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
