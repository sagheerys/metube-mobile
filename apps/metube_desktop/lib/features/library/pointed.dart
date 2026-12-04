import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/link/point_worker.dart';

// The clips a linked assistant pointed at, marked in the library: a glow
// on each, a bar under the heading that says who pointed and lets go of
// the marks, and a scroll to the first of them.

/// Scrolls [controller] to the first pointed clip of [order] (the clips as
/// shown, by canonical URL) whenever an assistant points, and holds the
/// keys that find a pointed clip on screen.
class PointedScroll extends ConsumerStatefulWidget {
  const PointedScroll({
    super.key,
    required this.controller,
    required this.order,
    required this.child,
  });

  final ScrollController controller;
  final List<String> order;
  final Widget child;

  /// The key for the pointed clip [url] in the list around [context]; null
  /// in a list that does not scroll to them.
  static GlobalKey? keyOf(BuildContext context, String url) => context
      .dependOnInheritedWidgetOfExactType<_PointedKeys>()
      ?.state
      ._keyOf(url);

  @override
  ConsumerState<PointedScroll> createState() => _PointedScrollState();
}

class _PointedScrollState extends ConsumerState<PointedScroll> {
  final _keys = <String, GlobalKey>{};
  int? _scrolledFor;

  GlobalKey _keyOf(String url) => _keys.putIfAbsent(url, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    // The page opened for a pointing: the list is laid out after this
    // frame, and only then can it be scrolled.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _follow(ref.read(pointWorkerProvider)),
    );
  }

  void _follow(PointedClips? pointed) {
    if (!mounted || pointed == null || pointed.serial == _scrolledFor) return;
    final index = widget.order.indexWhere(pointed.contains);
    // Hidden by a search the user typed: the bar still says how many.
    if (index < 0) return;
    _scrolledFor = pointed.serial;
    unawaited(_scrollTo(widget.order[index], index));
  }

  /// A list far longer than the window builds only the clips near what is
  /// shown, so a clip far down has no place on screen to scroll to yet.
  /// The list jumps to where that clip should be, by its share of the
  /// list, and then brings it fully into view.
  Future<void> _scrollTo(String url, int index) async {
    final glide = mtMotionDuration(context, MTMotion.medium);
    for (var tries = 0; tries < 4 && mounted; tries++) {
      final placed = _keys[url]?.currentContext;
      if (placed != null && placed.mounted) {
        await Scrollable.ensureVisible(
          placed,
          alignment: 0.3,
          duration: glide,
          curve: MTMotion.ease,
        );
        return;
      }
      if (!widget.controller.hasClients) return;
      final position = widget.controller.position;
      final share = index / math.max(1, widget.order.length - 1);
      position.jumpTo(position.maxScrollExtent * share);
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pointWorkerProvider, (_, pointed) {
      // After the frame that lays out the list again with the marks.
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(pointed));
    });
    return _PointedKeys(state: this, child: widget.child);
  }
}

class _PointedKeys extends InheritedWidget {
  const _PointedKeys({required this.state, required super.child});

  final _PointedScrollState state;

  @override
  bool updateShouldNotify(_PointedKeys old) => old.state != state;
}

/// The glow on a clip an assistant pointed at: the accent around it,
/// breathing three times and then still, or still from the start when the
/// system asks for less motion.
class PointedGlow extends StatefulWidget {
  const PointedGlow({super.key, required this.serial, required this.child});

  /// The pointing it shows; a new one breathes again.
  final int serial;
  final Widget child;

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
    if (old.serial != widget.serial) _start();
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
    final corner = BorderRadius.circular(MTCorners.desktop.card);
    return AnimatedBuilder(
      animation: _breath,
      child: widget.child,
      builder: (context, child) {
        // Three soft breaths that end on the glow they started from.
        final t = _breath.value;
        final strength = 0.5 + 0.5 * math.sin(math.pi * 3 * t).abs();
        return Container(
          decoration: BoxDecoration(
            borderRadius: corner,
            boxShadow: [
              BoxShadow(
                color: p.accent.withValues(alpha: 0.6 * strength),
                blurRadius: MTSpace.lg,
                spreadRadius: MTSpace.xxs / 2,
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: corner,
            border: Border.all(color: p.accent, width: 2),
          ),
          child: child,
        );
      },
    );
  }
}

/// "Pointed out by Claude Desktop · 3 clips · Clear", under the library's
/// heading while an assistant's marks are shown. Clear lets go of the marks
/// and nothing else.
class PointedBar extends ConsumerWidget {
  const PointedBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pointed = ref.watch(pointWorkerProvider);
    if (pointed == null) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final who = pointed.assistant;
    final line = mtMetaLine([
      who == null
          ? l.desktopAssistantPointedByAny
          : l.desktopAssistantPointedBy(who),
      l.transcriptsClips(pointed.urls.length),
    ]);
    // Over the page's own ground: the night accent is see-through, and the
    // list scrolls under the pinned heading.
    return ColoredBox(
      color: p.bg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          MTSpace.xl,
          0,
          MTSpace.xl,
          MTSpace.xs,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.accentSoft,
            borderRadius: BorderRadius.circular(MTCorners.desktop.card),
            border: Border.all(color: p.accent.withValues(alpha: 0.4)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MTSpace.md,
              vertical: MTSpace.xs,
            ),
            child: LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  MTIcon(MTIcons.sparkle, size: 16, color: p.accentInk),
                  const SizedBox(width: MTSpace.sm),
                  Expanded(
                    child: Text(
                      line,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: p.ink),
                    ),
                  ),
                  const SizedBox(width: MTSpace.sm),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.4),
                    child: MTLinkButton(
                      label: l.desktopAssistantPointedClear,
                      icon: MTIcons.close,
                      onPressed: ref.read(pointWorkerProvider.notifier).clear,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
