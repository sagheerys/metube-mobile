import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/mt_theme_x.dart';
import '../tokens/tokens.dart';
import 'mt_polish.dart';

/// **A settings row a search can find**: marked with the [id] the settings
/// index gives it, it scrolls into view and lights up for a moment when
/// that id is asked for, then looks as it always does.
///
/// The ask is kept until the row is built, because the search first opens
/// the page and the row only exists once the page does.
class MTSettingFlash extends StatefulWidget {
  const MTSettingFlash({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  /// The [id] of a row that is one of a list (a task, an info line) rather
  /// than a setting: marked so the index's guard knows it was not missed,
  /// and never asked for.
  static const unlisted = '';

  /// The row a search asked for and that has not lit yet.
  static final ValueNotifier<String?> wanted = ValueNotifier(null);

  /// Brings the row marked [id] into view and lights it, now if it is
  /// shown, or as soon as its page builds it.
  static void request(String id) {
    // The same row asked twice in a row still lights the second time.
    wanted.value = null;
    wanted.value = id;
  }

  @override
  State<MTSettingFlash> createState() => _MTSettingFlashState();
}

class _MTSettingFlashState extends State<MTSettingFlash>
    with SingleTickerProviderStateMixin {
  late final _light = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    MTSettingFlash.wanted.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    MTSettingFlash.wanted.removeListener(_check);
    _light.dispose();
    super.dispose();
  }

  void _check() {
    if (!mounted || MTSettingFlash.wanted.value != widget.id) return;
    MTSettingFlash.wanted.value = null;
    final move = mtMotionDuration(context, MTMotion.medium);
    unawaited(
      Scrollable.ensureVisible(
        context,
        alignment: 0.3,
        duration: move,
        curve: MTMotion.ease,
      ),
    );
    // With motion reduced it still lights, without fading in or out.
    final fade = mtMotionDuration(context, MTMotion.reveal);
    final total = MTMotion.found + fade * 2;
    _light
      ..duration = total
      ..value = 0;
    unawaited(_light.forward());
  }

  /// Up in a fade, held, then down in the same fade.
  double get _strength {
    final total = _light.duration?.inMilliseconds ?? 0;
    if (total == 0 || _light.value == 0 || _light.value == 1) return 0;
    final fade = (total - MTMotion.found.inMilliseconds) / 2 / total;
    if (fade <= 0) return 1;
    final t = _light.value;
    if (t < fade) return t / fade;
    if (t > 1 - fade) return (1 - t) / fade;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final soft = MTThemeX.of(context).palette.accentSoft;
    // The light is a box around a transparent Material, never a box between
    // a list tile and its Material: a tile draws its press on the nearest
    // Material, which must be above the light for the press to show. Both
    // stay in place when unlit, so the row inside is never rebuilt.
    return AnimatedBuilder(
      animation: _light,
      // The light reaches a little past the row on both sides, so its edge
      // never sits on the row's first letter; the row keeps its own size.
      builder: (context, child) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: -MTSpace.sm,
            right: -MTSpace.sm,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color.lerp(soft.withValues(alpha: 0), soft, _strength),
                borderRadius: BorderRadius.circular(MTRadius.chip),
              ),
            ),
          ),
          ?child,
        ],
      ),
      child: Material(type: MaterialType.transparency, child: widget.child),
    );
  }
}
