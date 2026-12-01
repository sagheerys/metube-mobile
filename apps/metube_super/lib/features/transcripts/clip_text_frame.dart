import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

/// A clip's text as the phone frames it: a sheet that drags up from the
/// bottom, or, [inSheet] false, a panel beside the video that scrolls with
/// [panelScroll], which is given then. [body] lays out what is inside,
/// given its scroll.
Widget clipTextFrame({
  required bool inSheet,
  required Widget Function(ScrollController scroll) body,
  ScrollController? panelScroll,
}) {
  if (inSheet) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scroll) => Padding(
        padding: EdgeInsets.fromLTRB(
          MTSpace.xl,
          MTSpace.lg,
          MTSpace.xl,
          mtSheetBottomPad(context),
        ),
        child: body(scroll),
      ),
    );
  }
  return Padding(
    padding: const EdgeInsets.fromLTRB(
      MTSpace.lg,
      MTSpace.md,
      MTSpace.lg,
      MTSpace.md,
    ),
    child: body(panelScroll!),
  );
}
