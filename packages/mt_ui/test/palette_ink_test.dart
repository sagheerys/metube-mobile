import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// Secondary and tertiary text inks.
///
/// A translucent text colour is painted once per glyph, so where two
/// joined Arabic letters overlap the ink lands twice: knots along every
/// word, dark by day and bright by night. The inks are therefore opaque,
/// each equal to the translucent ink it replaced once laid on its ground.
void main() {
  // What each ink was: the main ink at this strength.
  const strengths = {
    Brightness.light: (ink2: 0.68, ink3: 0.45),
    Brightness.dark: (ink2: 0.66, ink3: 0.42),
  };

  bool near(Color a, Color b) =>
      ((a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs()) * 255 <= 4;

  for (final variant in MTVariant.values) {
    for (final brightness in Brightness.values) {
      final p = MTPalette.of(variant, brightness);
      final name = '${variant.name} ${brightness.name}';

      test('**the guard**: the text inks are opaque: $name', () {
        expect(p.ink2.a, 1);
        expect(p.ink3.a, 1);
      });

      test('each ink looks as its translucent one did on its ground: '
          '$name', () {
        // By day text sits on the page; by night mostly on cards.
        final ground = brightness == Brightness.light ? p.bg : p.card;
        final was = strengths[brightness]!;
        Color laid(double strength) =>
            Color.alphaBlend(p.ink.withValues(alpha: strength), ground);
        expect(near(p.ink2, laid(was.ink2)), isTrue, reason: '${p.ink2}');
        expect(near(p.ink3, laid(was.ink3)), isTrue, reason: '${p.ink3}');
      });

      test('ink, ink2, ink3 step away from the ground in that order: '
          '$name', () {
        double apart(Color c) =>
            (c.computeLuminance() - p.bg.computeLuminance()).abs();
        expect(apart(p.ink), greaterThan(apart(p.ink2)));
        expect(apart(p.ink2), greaterThan(apart(p.ink3)));
      });
    }
  }
}
