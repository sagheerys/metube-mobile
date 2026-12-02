import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/shell/shell_state.dart';
import 'package:metube_desktop/shell/ui_zoom.dart';
import 'package:metube_desktop/shell/window_controls.dart';
import 'package:metube_desktop/shell/zoom_frame.dart';
import 'package:metube_desktop/shell/zoom_reorder.dart';
import 'package:mt_ui/mt_ui.dart';

/// A playlist dragged by its grip, with the interface at [zoom].
Widget _list(double zoom, ZoomReorder reorder) => ProviderScope(
  overrides: [
    initialUiZoomProvider.overrideWithValue(UiZoom(zoom)),
    windowControlsProvider.overrideWithValue(InertWindowControls()),
  ],
  child: MaterialApp(
    theme: mtTheme(MTVariant.superApp, Brightness.light),
    localizationsDelegates: MTLocalizations.localizationsDelegates,
    supportedLocales: MTLocalizations.supportedLocales,
    builder: (context, child) =>
        EmberZoomFrame(onChangeZoom: () {}, child: child!),
    home: Scaffold(
      body: ReorderableListView.builder(
        buildDefaultDragHandles: false,
        proxyDecorator: reorder.decorate,
        itemCount: 8,
        onReorderItem: (_, _) {},
        itemBuilder: (context, i) => reorder.line(
          SizedBox(
            key: ValueKey(i),
            height: 56,
            child: Row(
              children: [
                const SizedBox(width: 300),
                ReorderableDragStartListener(
                  index: i,
                  child: SizedBox(
                    width: 40,
                    height: 56,
                    child: Text('grip $i'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);

/// Where the dragged line is drawn: its top-left in the window, after the
/// move that keeps it under the pointer.
Offset _drawnAt(WidgetTester tester) {
  final proxy = tester.renderObject<RenderUnderPointer>(
    find.byWidgetPredicate((w) => w.runtimeType.toString() == '_UnderPointer'),
  );
  return proxy.localToGlobal(proxy.shift);
}

void main() {
  for (final zoom in const [1.0, 1.1, 1.5]) {
    testWidgets('**the guard**: at ${(zoom * 100).round()}% the dragged line '
        'stays where the pointer took it, not further out', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 800);
      addTearDown(tester.view.reset);
      final reorder = ZoomReorder();
      await tester.pumpWidget(_list(zoom, reorder));
      await tester.pumpAndSettle();

      final grip = find.text('grip 5');
      final line = tester.getRect(find.byKey(const ValueKey(5)).first);
      final start = tester.getCenter(grip);
      final gesture = await tester.startGesture(
        start,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(kLongPressTimeout);
      const move = Offset(0, -120);
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump();
      await gesture.moveBy(move - const Offset(0, -20));
      await tester.pump();

      // The line's corner, carried exactly as far as the pointer went.
      final drawn = _drawnAt(tester);
      final expected = line.topLeft + move;
      expect(drawn.dx, closeTo(expected.dx, 1.5));
      expect(drawn.dy, closeTo(expected.dy, 1.5));
      await gesture.up();
      await tester.pumpAndSettle();
    });
  }
}
