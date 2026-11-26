import 'package:flutter/widgets.dart';
import 'package:mt_ui/mt_ui.dart';

import 'palette_model.dart';
import 'palette_rows.dart';

/// A row the palette builds with its place in the order Enter follows.
typedef PalettePick = Widget Function(
  String spoken,
  Widget Function(bool on) build,
);

/// The searches kept, offered before a word is typed.
List<Widget> paletteSavedSection({
  required MTLocalizations l,
  required PaletteResults results,
  required PalettePick pick,
}) => [
  if (results.saved.isNotEmpty) PaletteHeader(l.desktopPaletteSaved),
  for (final search in results.saved)
    pick(
      search.name,
      (on) =>
          CommandRow(icon: MTIcons.search, label: search.name, selected: on),
    ),
];

/// The commands that fit, then "Save this search" when it is offered.
List<Widget> paletteCommandSection({
  required MTLocalizations l,
  required PaletteResults results,
  required PalettePick pick,
}) => [
  if (results.commands.isNotEmpty) PaletteHeader(l.desktopPaletteCommands),
  for (final command in results.commands)
    pick(
      command.label,
      (on) =>
          CommandRow(icon: command.icon, label: command.label, selected: on),
    ),
  if (results.canSave)
    pick(
      l.desktopPaletteSave,
      (on) => CommandRow(
        icon: MTIcons.plus,
        label: l.desktopPaletteSave,
        selected: on,
      ),
    ),
];
