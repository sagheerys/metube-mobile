import 'package:flutter/material.dart';

import '../icons/mt_icon.dart';
import '../icons/mt_icon_data.dart';
import '../icons/mt_icons.dart';
import '../tokens/tokens.dart';
import 'mt_desktop_app.dart';

/// **Light Wahaj touches** (requested 2026-09-04: "motion on some icons,
/// light touches, pretty and consistent and suited to both apps").
///
/// Three small components used by both apps. All of them take their
/// durations from [MTMotion], none of them bounces (log §4: `elasticOut`
/// and `bounceOut` are forbidden), and all of them switch themselves off
/// when the system asks to reduce motion.

/// The effective duration: zero when the system asks to reduce motion.
Duration mtMotionDuration(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

/// **A light shrink while pressed**, which says "this is a button" before
/// it does anything.
///
/// It wraps `InkWell` rather than replacing it: the ripple stays and the
/// shrink is added. It listens at the pointer level rather than through a
/// `GestureDetector`, so it never competes for the tap.
class MTPressable extends StatefulWidget {
  const MTPressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = MTMotion.pressScale,
  });

  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<MTPressable> createState() => _MTPressableState();
}

class _MTPressableState extends State<MTPressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down == down || !widget.enabled) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.deferToChild,
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: mtMotionDuration(context, MTMotion.tap),
      // Decisive on the way down, calm on the way back up.
      curve: _down ? MTMotion.exit : MTMotion.entrance,
      child: widget.child,
    ),
  );
}

/// **Swapping an icon in place**: the old one fades while shrinking and the
/// new one grows from [MTMotion.iconSwapScale] to full size. No jump
/// between play and pause, or between an empty and a filled heart.
///
/// The icon itself is the key, so nothing animates unless it changes.
class MTIconSwap extends StatelessWidget {
  const MTIconSwap({
    super.key,
    required this.icon,
    this.size,
    this.color,
    this.semanticLabel,
    this.shadows,
    this.matchTextDirection = false,
  });

  final MTIconData icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final List<Shadow>? shadows;
  final bool matchTextDirection;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: mtMotionDuration(context, MTMotion.tap),
    switchInCurve: MTMotion.entrance,
    switchOutCurve: MTMotion.exit,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(
          begin: MTMotion.iconSwapScale,
          end: 1,
        ).animate(animation),
        child: child,
      ),
    ),
    child: MTIcon(
      icon,
      key: ValueKey(icon.name),
      size: size,
      color: color,
      semanticLabel: semanticLabel,
      shadows: shadows,
      matchTextDirection: matchTextDirection,
    ),
  );
}

/// What an item's thumbnail shows when it has no cover: on the phones a
/// music note, as always; in the Windows app the headphones for audio and
/// the clip mark for video.
Widget mtCoverPlaceholder(
  BuildContext context, {
  required double size,
  required Color color,
  bool audio = false,
}) => Center(
  child: MTIcon(
    MTDesktopApp.isDesktop(context)
        ? (audio ? MTIcons.headphones : MTIcons.library)
        : MTIcons.music,
    size: size,
    color: color,
  ),
);

/// **A "rising sheet" transition**: the screen rises whole from the bottom
/// while the one beneath it dims slightly. For screens that expand out of a
/// bottom element, such as the mini player opening the audio screen. Going
/// back reverses it, so it looks like it returned where it came from.
///
/// Used with `CustomTransitionPage` in the route table. It does not replace
/// the horizontal screen transition used everywhere else.
Widget mtSheetPageTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (MediaQuery.disableAnimationsOf(context)) return child;
  final rise = CurvedAnimation(
    parent: animation,
    curve: MTMotion.entrance,
    reverseCurve: MTMotion.exit,
  );
  return SlideTransition(
    position: Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(rise),
    child: child,
  );
}

/// **The chosen place's icon gives a short pulse** as it fills: a little
/// smaller, a little larger, then still, in under a quarter of a second. It
/// says "you are here now" where the fill alone would change in a single frame.
///
/// It plays when [active] turns on, and on its first frame too when
/// [onMount] (the rail builds the chosen icon afresh each time). The
/// system's "remove animations" leaves the icon still.
class MTChosenPulse extends StatefulWidget {
  const MTChosenPulse({
    super.key,
    required this.active,
    required this.child,
    this.onMount = false,
  });

  final bool active;
  final bool onMount;
  final Widget child;

  /// The whole pulse: long enough to be seen, short enough not to wait on.
  static const duration = Duration(milliseconds: 240);

  @override
  State<MTChosenPulse> createState() => _MTChosenPulseState();
}

class _MTChosenPulseState extends State<MTChosenPulse>
    with SingleTickerProviderStateMixin {
  // At rest until a choice plays it, so an unchosen icon never moves.
  late final _controller = AnimationController(
    vsync: this,
    duration: MTChosenPulse.duration,
    value: 1,
  );

  late final Animation<double> _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.82,
        end: 1.1,
      ).chain(CurveTween(curve: MTMotion.entrance)),
      weight: 60,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.1,
        end: 1.0,
      ).chain(CurveTween(curve: MTMotion.ease)),
      weight: 40,
    ),
  ]).animate(_controller);

  @override
  void initState() {
    super.initState();
    if (widget.active && widget.onMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
  }

  @override
  void didUpdateWidget(MTChosenPulse old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _play();
  }

  void _play() {
    if (!mounted ||
        mtMotionDuration(context, MTChosenPulse.duration) == Duration.zero) {
      return;
    }
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
