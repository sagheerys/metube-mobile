import 'package:flutter/widgets.dart';

import '../icons/mt_icon_data.dart';
import '../theme/mt_theme.dart';
import '../tokens/tokens.dart';

/// One destination of the shell, drawn as a bottom bar item on a phone and
/// as a rail item from medium width.
class MTNavItem {
  const MTNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.dot,
  });

  /// The outline, for a place not chosen.
  final MTIconData icon;

  /// The same glyph filled, while the place is chosen: the place you are in
  /// reads at a glance, not by the pill alone.
  final MTIconData selectedIcon;
  final String label;

  /// A dot on the icon, for something waiting in that place that has no
  /// count, such as an update. This text says what, to a screen reader;
  /// null for no dot.
  final String? dot;
}

/// [child] with a small dot over its corner while [label] is set: the mark
/// that something waits behind an icon, in the app's own accent so it reads
/// as news and not as an error.
///
/// It stands outside whatever moves the icon (the chosen place's pulse, the
/// swap between outline and fill), so the dot sits still on either face.
/// [child] keeps its place in the tree with and without the dot: Material's
/// `Badge` drops out of the tree when it has nothing to show, which builds
/// the icon under it afresh, and pulses it, each time the dot comes or goes.
class MTNavDot extends StatelessWidget {
  const MTNavDot({super.key, required this.label, required this.child});

  /// What waits, said to a screen reader as the place's value; null hides the
  /// dot. A host that hides its children from screen readers (the bottom bar
  /// speaks for its own) says it itself.
  final String? label;
  final Widget child;

  /// The dot itself, for a test to find.
  static const dotKey = ValueKey('nav-dot');

  @override
  Widget build(BuildContext context) => Semantics(
    value: label,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (label != null)
          PositionedDirectional(
            top: 0,
            end: 0,
            child: SizedBox.square(
              key: dotKey,
              dimension: MTSpace.xs,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: MTThemeX.of(context).palette.accent,
                  shape: const CircleBorder(),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
