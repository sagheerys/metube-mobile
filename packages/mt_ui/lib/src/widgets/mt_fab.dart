import 'package:flutter/material.dart';

import '../theme/mt_theme.dart';
import '../tokens/tokens.dart';
import 'mt_polish.dart';

import '../icons/mt_icon.dart';
import '../icons/mt_icon_data.dart';
import '../icons/mt_icons.dart';

/// The room a scrolling list keeps under its last row on a screen with a
/// floating button, so that row can be scrolled clear of the button and
/// still be tapped.
///
/// The button stands its margin above the system's navigation inset and is
/// at most Material's 56 high, so the list ends a margin above its top.
double mtFabClearance(BuildContext context) =>
    _fabSide +
    2 * kFloatingActionButtonMargin +
    MediaQuery.paddingOf(context).bottom;

const double _fabSide = 56;

/// **The floating add button: a glyph, never words** (owner's decision
/// 2026-12-03). A square in the accent colour that covers a thumb's width
/// of the list beneath it, where the worded button covered the ends of the
/// last rows. Its [label] is still its name: said by a screen reader and
/// shown when a pointer rests on it.
///
/// A link waiting in the clipboard turns the glyph into "paste", deepens
/// the colour and rings the button softly, so the change is seen without a
/// word. [adds] puts a small plus before [icon], for a button that adds
/// something other than a link (a channel), so the two never look alike.
class MTFab extends StatelessWidget {
  const MTFab({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = MTIcons.plus,
    this.adds = false,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback onPressed;
  final MTIconData icon;

  /// A small plus before [icon]: "add a [icon]".
  final bool adds;

  /// The "link ready to paste" state.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final duration = mtMotionDuration(context, MTMotion.tap);
    final radius = BorderRadius.circular(MTRadius.fab);
    final glyph = MTIconSwap(
      icon: highlighted ? MTIcons.paste : icon,
      size: 24,
      color: p.onAccent,
    );
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: MTPressable(
          // **The swap is animated** (polish 2026-09-04): the colour
          // dissolves, the glyphs trade places and the ring grows in. All
          // used to jump at once the moment something was copied.
          child: AnimatedContainer(
            duration: duration,
            curve: MTMotion.entrance,
            constraints: const BoxConstraints(
              minWidth: _fabSide,
              minHeight: _fabSide,
              maxHeight: _fabSide,
            ),
            decoration: BoxDecoration(
              color: highlighted ? p.accentDeep : p.accent,
              borderRadius: radius,
              boxShadow: [
                ...MTShadow.float,
                if (highlighted)
                  BoxShadow(
                    color: p.accent.withValues(alpha: 0.35),
                    spreadRadius: MTSpace.xxs,
                  ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: onPressed,
                borderRadius: radius,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: MTSpace.md),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (adds && !highlighted) ...[
                        MTIcon(MTIcons.plus, size: 16, color: p.onAccent),
                        const SizedBox(width: MTSpace.xxs),
                      ],
                      glyph,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
