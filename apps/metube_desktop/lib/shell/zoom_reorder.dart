import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// **A dragged line that stays under the pointer at every interface
/// size.**
///
/// Ember scales the whole interface below the navigator ([EmberZoomFrame]),
/// overlay included, while a reorderable list places the line being dragged
/// by the pointer's position in the window, as if nothing were scaled. At
/// 110% the line was drawn a tenth further from the window's corner than
/// the pointer, and further still the farther the pointer went.
///
/// One per list: [line] wraps each line to learn where in it the drag
/// began, and [decorate] is the list's `proxyDecorator`. At 100% nothing
/// moves.
class ZoomReorder {
  /// Where in its line the pointer went down, in the line's own units.
  Offset _grab = Offset.zero;

  /// [child] with its key kept on the outside, as the list requires.
  Widget line(Widget child) => Listener(
    key: child.key,
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) => _grab = e.localPosition,
    child: child,
  );

  /// The list's own lift (a shadow that grows as the line is picked up),
  /// put back under the pointer.
  Widget decorate(Widget child, int index, Animation<double> animation) =>
      _UnderPointer(
        grab: _grab,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Material(
            elevation: lerpDouble(
              0,
              6,
              Curves.easeInOut.transform(animation.value),
            )!,
            child: child,
          ),
          child: child,
        ),
      );
}

class _UnderPointer extends SingleChildRenderObjectWidget {
  const _UnderPointer({required this.grab, super.child});

  final Offset grab;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderUnderPointer(
    grab,
    Overlay.of(context).context.findRenderObject()! as RenderBox,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderUnderPointer renderObject,
  ) {
    renderObject.grab = grab;
  }
}

/// The dragged line, drawn where the pointer is (see [ZoomReorder]).
class RenderUnderPointer extends RenderProxyBox {
  RenderUnderPointer(this.grab, this._overlay);

  Offset grab;
  final RenderBox _overlay;

  /// How far to move the line, in its own units: from where the list put
  /// it to where the pointer is.
  ///
  /// The list put it at `pointer - grab - origin` in the overlay's units,
  /// with the pointer and origin in the window's. Divided by the scale,
  /// those become `(here + grab) / scale - grab`, here being where it was
  /// put.
  @visibleForTesting
  Offset get shift {
    if (!attached || !_overlay.attached || size.width == 0) return Offset.zero;
    final origin = _overlay.localToGlobal(Offset.zero);
    final at = localToGlobal(Offset.zero);
    final scale =
        (localToGlobal(Offset(size.width, 0)).dx - at.dx) / size.width;
    if ((scale - 1).abs() < 0.001) return Offset.zero;
    final here = (at - origin) / scale;
    return (here + grab) / scale - grab - here;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child != null) context.paintChild(child, offset + shift);
  }
}
