import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/mt_theme.dart';
import '../tokens/tokens.dart';
import 'mt_motion.dart';
import 'mt_polish.dart';

import '../icons/mt_icon_data.dart';
import '../icons/mt_icons.dart';

/// The room a scrolling list keeps under its last row on a screen with a
/// floating button, so that row can be scrolled clear of the button and
/// still be tapped.
///
/// The button stands its margin above the system's navigation inset and is
/// at most Material's 56 high, so the list ends a margin above its top.
double mtFabClearance(BuildContext context) =>
    _fabHeight +
    2 * kFloatingActionButtonMargin +
    MediaQuery.paddingOf(context).bottom;

const double _fabHeight = 56;

/// **Whether the add button has folded to its icon.** In full, with its
/// words, it stands over the last rows of a list; folded it covers a
/// thumb's width. It folds as the list is scrolled down, when the reader
/// is reading and not adding, and opens again on the way up or at the top,
/// where a newcomer first meets it and needs the words.
///
/// The button and the list are siblings in the scaffold, so this is what
/// they share: [watch] wraps the body, and the button listens.
class MTFabShrink extends ValueNotifier<bool> {
  MTFabShrink() : super(false);

  Widget watch(Widget body) => NotificationListener<ScrollNotification>(
    onNotification: _on,
    child: body,
  );

  bool _on(ScrollNotification n) {
    // A row of chips scrolled sideways says nothing about reading on.
    if (n.metrics.axis != Axis.vertical) return false;
    if (n.metrics.pixels <= n.metrics.minScrollExtent) {
      value = false;
    } else if (n is ScrollUpdateNotification) {
      // By how far the list really moved: a drag on a list too short to
      // scroll announces a direction too, and moves nothing.
      final moved = n.scrollDelta ?? 0;
      if (moved > 0) value = true;
      if (moved < 0) value = false;
    }
    return false;
  }
}

/// The approved "add link" button: a rounded rectangular FAB in the accent
/// colour with a translucent icon box. Its label and icon change when a
/// link is waiting in the clipboard.
class MTFab extends StatelessWidget {
  const MTFab({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = MTIcons.plus,
    this.highlighted = false,
    this.shrink,
  });

  final String label;
  final VoidCallback onPressed;
  final MTIconData icon;

  /// The "link ready to paste" state: a paste icon and a colour pulse.
  final bool highlighted;

  /// Folds the button to its icon while true; see [MTFabShrink]. A link
  /// waiting to be pasted keeps it open: that state is its words.
  final ValueListenable<bool>? shrink;

  @override
  Widget build(BuildContext context) {
    final shrink = this.shrink;
    if (shrink == null) return _button(context, compact: false);
    return ValueListenableBuilder<bool>(
      valueListenable: shrink,
      builder: (context, folded, _) =>
          _button(context, compact: folded && !highlighted),
    );
  }

  Widget _button(BuildContext context, {required bool compact}) {
    final p = MTThemeX.of(context).palette;
    final duration = mtMotionDuration(context, MTMotion.tap);
    final labelStyle = TextStyle(
      fontFamily: MTType.body,
      package: MTType.package,
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: p.onAccent,
    );
    // **The swap between "add link" and "link ready" is animated** (polish
    // 2026-09-04): the colour dissolves, the icons trade places and the
    // width stretches with the label. All three used to jump at once the
    // moment something was copied.
    // **A bound on the width, because nothing else gives it one.** The
    // Scaffold's floating slot lets this button grow as wide as its label
    // wants, so a long label at a large text scale walks off the right of
    // a narrow screen: "Follow a channel" at ×1.3 on 320dp overflowed by
    // 35 pixels (device matrix, 2026-09-20). Today's shipped labels are
    // short enough, but more languages are planned whose words are not.
    final media = MediaQuery.of(context);
    final maxWidth = media.size.width - MTSpace.pagePad * 2;

    // Folded, the words are gone from the screen but not from a screen
    // reader, nor from a mouse held over the button.
    return Tooltip(
      message: compact ? label : '',
      child: _body(context, p, duration, labelStyle, maxWidth, compact),
    );
  }

  Widget _body(
    BuildContext context,
    MTPalette p,
    Duration duration,
    TextStyle labelStyle,
    double maxWidth,
    bool compact,
  ) {
    return MTPressable(
      child: AnimatedContainer(
        duration: duration,
        curve: MTMotion.entrance,
        decoration: BoxDecoration(
          color: highlighted ? p.accentDeep : p.accent,
          borderRadius: BorderRadius.circular(MTRadius.fab),
          boxShadow: MTShadow.float,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(MTRadius.fab),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(MTRadius.fab),
            child: AnimatedPadding(
              duration: duration,
              curve: MTMotion.entrance,
              padding: EdgeInsetsDirectional.fromSTEB(
                MTSpace.md + 1,
                MTSpace.md + 1,
                compact ? MTSpace.md + 1 : MTSpace.xl,
                MTSpace.md + 1,
              ),
              child: AnimatedSize(
                duration: duration,
                curve: MTMotion.entrance,
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // The glyph alone: a tinted square inside the button
                      // was a box within a box (log §4, 2026-10-31).
                      MTIconSwap(
                        icon: highlighted ? MTIcons.paste : icon,
                        size: 20,
                        color: p.onAccent,
                      ),
                      if (!compact) ...[
                        const SizedBox(width: MTSpace.sm),
                        // **Flexible, so the label yields before the row
                        // does.** The icon keeps its size; only the words
                        // are shortened, and only on the screens where
                        // they would not have fitted at all.
                        Flexible(
                          child: MTAnimatedSwap(
                            child: Text(
                              label,
                              key: ValueKey(label),
                              style: labelStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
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
