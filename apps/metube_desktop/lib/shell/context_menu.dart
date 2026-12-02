import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

/// One line of a right-click menu; null [value] draws a divider.
class EmberMenuEntry<T> {
  const EmberMenuEntry(
    this.value,
    this.icon,
    this.label, {
    this.danger = false,
    this.shortcut,
    this.live,
    this.enabled = true,
    this.note,
  }) : assert(value != null),
       heading = false;

  /// A group's name above its entries, not itself a choice.
  const EmberMenuEntry.heading(this.label)
    : value = null,
      icon = null,
      danger = false,
      shortcut = null,
      live = null,
      enabled = false,
      note = null,
      heading = true;

  const EmberMenuEntry.divider()
    : value = null,
      icon = null,
      label = '',
      danger = false,
      shortcut = null,
      live = null,
      enabled = false,
      note = null,
      heading = false;

  final bool heading;

  /// Off, with [note] saying why: shown rather than hidden, so the user
  /// learns the choice exists and what it waits for.
  final bool enabled;
  final String? note;

  final T? value;
  final MTIconData? icon;
  final String label;

  /// The key that does the same on a chosen clip, written as the
  /// shortcuts sheet writes it ("Ctrl C"): shown so the menu teaches it.
  final String? shortcut;

  /// The label read again while the menu is open, for a line that counts
  /// (a translation's percent): the menu is built once when it opens, and
  /// [label] alone would stay at the number it opened with.
  final String Function(WidgetRef ref)? live;

  /// Drawn in the error colour: deleting, unfollowing. Kept last.
  final bool danger;
}

/// The Wahaj right-click menu: a card sheet with a hairline, one row per
/// action with its icon, opened at the pointer.
///
/// [globalPosition] is where the click landed in the window. The menu is
/// laid out in the overlay, which the interface size scales, so the point
/// is carried into the overlay's own coordinates first; used raw it lands
/// off the pointer at any size but 100%.
Future<T?> showEmberMenu<T>(
  BuildContext context,
  Offset globalPosition,
  List<EmberMenuEntry<T>> entries,
) {
  final p = MTThemeX.of(context).palette;
  final text = Theme.of(context).textTheme;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final at = overlay.globalToLocal(globalPosition);
  final size = overlay.size;
  final iconRoom = entries.any((e) => e.icon != null);
  final row = emberMenuRowHeight(entries, size.height);
  return showMenu<T>(
    context: context,
    // At the app's pace: in as a page comes, out as quickly as a hover;
    // Flutter's own took 300 ms each way.
    popUpAnimationStyle: AnimationStyle(
      duration: mtMotionDuration(context, MTMotion.page),
      reverseDuration: mtMotionDuration(context, MTMotion.fast),
      curve: MTMotion.entrance,
      reverseCurve: MTMotion.exit,
    ),
    // The menu opens on the reading side of the pointer, as Windows' own
    // do: rightwards in English, leftwards in Arabic, and only turns back
    // at the window's edge. Given a point, Flutter opens it towards the
    // wider half instead; insets that do not mirror each other tell it
    // which edge to align.
    position: Directionality.of(context) == TextDirection.rtl
        ? RelativeRect.fromLTRB(
            size.width,
            at.dy,
            size.width - at.dx,
            size.height - at.dy,
          )
        : RelativeRect.fromLTRB(at.dx, at.dy, size.width, size.height - at.dy),
    // Wider than Flutter's 280 only where a row has a note beside it: an
    // Arabic row and its note were both cut at the default. Other menus
    // keep their width, so they still open on the reading side.
    constraints: entries.any((e) => e.note != null)
        ? const BoxConstraints(minWidth: 112, maxWidth: 420)
        : null,
    color: p.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MTCorners.desktop.card),
      side: BorderSide(color: p.line2, width: MTThemeX.of(context).hairline),
    ),
    items: [
      for (final entry in entries)
        if (entry.value case final value?)
          PopupMenuItem<T>(
            value: value,
            enabled: entry.enabled,
            height: row,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (entry.icon case final icon?) ...[
                  MTIcon(
                    icon,
                    size: MTDensity.desktop.icon,
                    color: entry.danger ? p.err : p.ink2,
                  ),
                  const SizedBox(width: MTSpace.sm),
                ] else if (iconRoom)
                  // Its icon's room kept, so the labels line up (a check by
                  // the chosen one alone).
                  SizedBox(width: MTDensity.desktop.icon + MTSpace.sm),
                // Filling the row sets each hint at the menu's far edge,
                // in one column down the menu.
                Expanded(
                  child: Consumer(
                    builder: (context, ref, _) => Text(
                      entry.live?.call(ref) ?? entry.label,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: !entry.enabled
                            ? p.ink3
                            : entry.danger
                            ? p.err
                            : p.ink,
                      ),
                    ),
                  ),
                ),
                if (entry.note case final note?) ...[
                  const SizedBox(width: MTSpace.lg),
                  // Its own width up to about half the menu's, the label
                  // keeping the rest: shared half and half, a short hint
                  // left room empty while the label beside it was cut.
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: MTSpace.xxl * 4,
                    ),
                    child: Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(color: p.ink3),
                    ),
                  ),
                ],
                if (entry.shortcut case final keys?) ...[
                  const SizedBox(width: MTSpace.lg),
                  // Capped, so at a large text size the keys shrink rather
                  // than push the row past the menu's edge.
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: MTSpace.xxl * 3,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        mtLtrRun(keys),
                        semanticsLabel: '',
                        style: text.labelSmall?.copyWith(color: p.ink3),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        else if (entry.heading)
          PopupMenuItem<T>(
            enabled: false,
            height: row * 0.75,
            child: Text(
              entry.label,
              style: text.labelSmall?.copyWith(color: p.ink3),
            ),
          )
        else
          const PopupMenuDivider(),
    ],
  );
}

/// The height of each row of a menu of [entries] in an overlay [room] tall:
/// the usual row while the menu fits, shorter rows in a short window so its
/// last line (often Delete) is not left below the edge, to be scrolled to.
/// Never under [emberMenuTightRow]: past that the menu scrolls instead.
double emberMenuRowHeight<T>(List<EmberMenuEntry<T>> entries, double room) {
  final rows = entries.where((e) => e.value != null).length;
  if (rows == 0) return MTDensity.desktop.row;
  final dividers = entries.length - rows;
  // Flutter keeps the menu 8 px from each edge of the overlay, pads its
  // list 8 px above and below, and gives a divider 16.
  final free = room - 4 * 8 - dividers * 16;
  return (free / rows).clamp(emberMenuTightRow, MTDensity.desktop.row);
}

/// The shortest a menu row gets: an icon and a line of small text.
const emberMenuTightRow = 28.0;

/// The keyboard's way to a right-click menu: the menu key, or Shift+F10,
/// pressed on whatever has focus inside [child] opens [onMenu] at the
/// middle of [child], as Windows' own lists do.
class MenuKey extends StatelessWidget {
  const MenuKey({super.key, required this.onMenu, required this.child});

  final ValueChanged<Offset>? onMenu;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onMenu = this.onMenu;
    if (onMenu == null) return child;
    void open() {
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached) return;
      onMenu(box.localToGlobal(box.size.center(Offset.zero)));
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.contextMenu): open,
        const SingleActivator(LogicalKeyboardKey.f10, shift: true): open,
      },
      child: child,
    );
  }
}
