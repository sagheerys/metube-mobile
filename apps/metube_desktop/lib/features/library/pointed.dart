import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/link/point_worker.dart';

export 'pointed_bar.dart';
export 'pointed_glow.dart';

// The clips a linked assistant pointed at, marked in the library: a glow
// on each, a bar under the heading that says who pointed, steps from one
// to the next and lets go of the marks, and a scroll to the first of them.

/// Where the bar's arrows stand among the pointed clips shown.
typedef PointedPlace = ({int at, int count, ValueChanged<int> step});

/// Scrolls [controller] to the first pointed clip of [order] (the clips as
/// shown, by canonical URL) whenever an assistant points, holds the keys
/// that find a pointed clip on screen, and the one the bar's arrows stand
/// on. F3 steps to the next of them and Shift+F3 back, from anywhere in
/// the list.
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

  static _PointedKeys? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PointedKeys>();

  /// The key for the pointed clip [url] in the list around [context]; null
  /// in a list that does not scroll to them.
  static GlobalKey? keyOf(BuildContext context, String url) =>
      _of(context)?.state._keyOf(url);

  /// Whether [url] is marked at full strength: the clip the arrows stand
  /// on, or every pointed clip while there is nothing to step between.
  static bool isCurrent(BuildContext context, String url) {
    final current = _of(context)?.current;
    return current == null || current == url;
  }

  /// The arrows' place, or null while fewer than two pointed clips are
  /// shown and there is nowhere to step.
  static PointedPlace? placeOf(BuildContext context) {
    final keys = _of(context);
    final current = keys?.current;
    if (keys == null || current == null) return null;
    return (
      at: keys.stops.indexOf(current),
      count: keys.stops.length,
      step: keys.state._step,
    );
  }

  @override
  ConsumerState<PointedScroll> createState() => _PointedScrollState();
}

class _PointedScrollState extends ConsumerState<PointedScroll> {
  final _keys = <String, GlobalKey>{};
  int? _scrolledFor;

  /// The clip the arrows stand on, and the pointing it belongs to: a new
  /// pointing starts again from the first clip shown.
  String? _at;
  int? _atFor;

  GlobalKey _keyOf(String url) => _keys.putIfAbsent(url, GlobalKey.new);

  /// The pointed clips in the order the list shows them, which is the
  /// order the arrows walk: down the page, never back and forth across it.
  List<String> _stops(PointedClips? pointed) => [
    if (pointed != null)
      for (final url in widget.order)
        if (pointed.contains(url)) url,
  ];

  String? _current(List<String> stops) =>
      stops.length < 2 ? null : (stops.contains(_at) ? _at : stops.first);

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

  /// One clip on, or back; past the last comes the first again, as in a
  /// find bar, so the arrows never go dead at an end.
  void _step(int by) {
    final stops = _stops(ref.read(pointWorkerProvider));
    final current = _current(stops);
    if (current == null) return;
    final url = stops[(stops.indexOf(current) + by) % stops.length];
    setState(() => _at = url);
    unawaited(_scrollTo(url, widget.order.indexOf(url)));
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
    final pointed = ref.watch(pointWorkerProvider);
    ref.listen(pointWorkerProvider, (_, pointed) {
      // After the frame that lays out the list again with the marks.
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(pointed));
    });
    if (pointed?.serial != _atFor) {
      _atFor = pointed?.serial;
      _at = null;
    }
    final stops = _stops(pointed);
    return _PointedKeys(
      state: this,
      stops: stops,
      current: _current(stops),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.f3): () => _step(1),
          const SingleActivator(LogicalKeyboardKey.f3, shift: true): () =>
              _step(-1),
        },
        child: widget.child,
      ),
    );
  }
}

class _PointedKeys extends InheritedWidget {
  const _PointedKeys({
    required this.state,
    required this.stops,
    required this.current,
    required super.child,
  });

  final _PointedScrollState state;
  final List<String> stops;
  final String? current;

  @override
  bool updateShouldNotify(_PointedKeys old) =>
      old.state != state ||
      old.current != current ||
      !listEquals(old.stops, stops);
}
