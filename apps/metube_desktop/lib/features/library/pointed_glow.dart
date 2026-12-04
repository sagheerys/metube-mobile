import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:mt_ui/mt_ui.dart';

/// How a pointed clip is laid out, which decides where its ring can go.
enum PointedFrame {
  /// A grid card, with a gutter all round it.
  card,

  /// A row of the list or the compact layout, touching the rows above and
  /// below it.
  row,
}

/// The glow on a clip an assistant pointed at: the accent around it,
/// breathing three times and then still, or still from the start when the
/// system asks for less motion.
///
/// **The ring stands clear of the clip**, drawn outside it and not over
/// it: a grid card keeps its title a few points from its edge, and a ring
/// on that edge touched the text. Nothing is laid out again for it, so no
/// card moves when the marks come or go.
class PointedGlow extends StatefulWidget {
  const PointedGlow({
    super.key,
    required this.serial,
    required this.child,
    this.frame = PointedFrame.card,
    this.current = true,
  });

  /// The pointing it shows; a new one breathes again.
  final int serial;
  final PointedFrame frame;

  /// The clip the bar's arrows stand on (or every clip, with nothing to
  /// step between): marked at full strength, the others softer. Becoming
  /// it breathes again, so the eye finds where the arrows went.
  final bool current;
  final Widget child;

  /// The ring, found by tests that measure the room it leaves.
  static const ringKey = ValueKey('pointed-ring');
  static const ringWidth = 2.0;

  /// The room between the clip and the inside of its ring.
  static const gap = MTSpace.xxs;

  /// How far the ring's outer edge stands outside the clip on each side.
  /// A card is ringed all round, within half the grid's gutter so that two
  /// neighbours' rings never touch. Rows have no gutter between them, so
  /// their ring stands out to the sides and runs along the top and bottom
  /// edges, centred on them: two pointed rows share one line instead of
  /// crossing, and the row's own padding is the room above and below.
  static EdgeInsets outsetOf(PointedFrame frame) => switch (frame) {
    PointedFrame.card => const EdgeInsets.all(gap + ringWidth),
    PointedFrame.row => const EdgeInsets.symmetric(
      horizontal: gap + ringWidth,
      vertical: ringWidth / 2,
    ),
  };

  @override
  State<PointedGlow> createState() => _PointedGlowState();
}

class _PointedGlowState extends State<PointedGlow>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: MTMotion.slow * 4,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      _start();
    } else if (still) {
      _breath.value = 1;
    }
  }

  @override
  void didUpdateWidget(PointedGlow old) {
    super.didUpdateWidget(old);
    if (old.serial != widget.serial || (widget.current && !old.current)) {
      _start();
    }
  }

  void _start() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.value = 1;
    } else {
      unawaited(_breath.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final out = PointedGlow.outsetOf(widget.frame);
    final corner = BorderRadius.circular(
      MTCorners.desktop.card + PointedGlow.gap,
    );
    final strong = widget.current;
    Widget around(Widget child) => Positioned(
      left: -out.left,
      top: -out.top,
      right: -out.right,
      bottom: -out.bottom,
      child: IgnorePointer(child: child),
    );
    return AnimatedBuilder(
      animation: _breath,
      child: widget.child,
      builder: (context, child) {
        // Three soft breaths that end on the glow they started from.
        final t = _breath.value;
        final strength = 0.5 + 0.5 * math.sin(math.pi * 3 * t).abs();
        return Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            // The glow behind the clip, the ring in front of the gap.
            around(
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: corner,
                  boxShadow: [
                    BoxShadow(
                      color: p.accent.withValues(
                        alpha: (strong ? 0.6 : 0.25) * strength,
                      ),
                      blurRadius: MTSpace.lg,
                      spreadRadius: MTSpace.xxs / 2,
                    ),
                  ],
                ),
              ),
            ),
            child!,
            around(
              DecoratedBox(
                key: PointedGlow.ringKey,
                decoration: BoxDecoration(
                  borderRadius: corner,
                  border: Border.all(
                    color: strong ? p.accent : p.accent.withValues(alpha: 0.45),
                    width: PointedGlow.ringWidth,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
