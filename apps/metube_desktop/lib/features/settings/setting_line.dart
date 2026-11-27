import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../shell/folded_text.dart';

/// One setting: its name, a line saying what it does, and its control at
/// the line's far end, with a hairline under it, so a pane reads as a list
/// of separate settings (the settings design, Desktop 08).
class SettingLine extends StatelessWidget {
  const SettingLine({
    super.key,
    required this.title,
    this.hint,
    this.value,
    this.trailing,
    this.searchId,
  });

  final String title;
  final String? hint;

  /// What it is set to, under the name (a folder, an address).
  final String? value;
  final Widget? trailing;

  /// Its mark in the settings index, so a search can bring it into view;
  /// [unlisted] for a line that is one of a list (an address, a backup, a
  /// device) rather than a setting. The index's guard reads it: a line
  /// with none is a setting the search was not told about.
  final String? searchId;

  /// The [searchId] of a line that is not a setting of its own.
  static const unlisted = '';

  /// The most of the line the control may take; the name has the rest.
  static const double controlShare = 0.45;

  @override
  Widget build(BuildContext context) {
    final line = _line(context);
    final id = searchId;
    return id == null || id.isEmpty
        ? line
        : MTSettingFlash(id: id, child: line);
  }

  Widget _line(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: p.line,
            width: MTThemeX.of(context).hairline,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MTSpace.md),
        child: LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.bodyLarge?.copyWith(color: p.ink)),
                    if (value case final value?)
                      // An address or a folder reads left to right; a value
                      // that is an Arabic sentence ("170,686 of 150,000" in
                      // Arabic) read that way put its numbers in the wrong
                      // order.
                      Text(
                        value,
                        textDirection: mtTextDirectionOf(
                          value,
                          TextDirection.ltr,
                        ),
                        style: text.bodySmall?.copyWith(color: p.ink2),
                      ),
                    if (hint case final hint?)
                      FoldedText(
                        hint,
                        style: text.labelSmall?.copyWith(color: p.ink3),
                      ),
                  ],
                ),
              ),
              if (trailing case final trailing?) ...[
                const SizedBox(width: MTSpace.lg),
                // At the far end, as wide as it needs up to its share: a
                // long label at a large text size wraps instead of
                // spilling.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: box.maxWidth * controlShare,
                  ),
                  child: trailing,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A setting that is on or off; [onChanged] null draws it unavailable.
class SwitchLine extends StatelessWidget {
  const SwitchLine({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.hint,
    this.searchId,
  });

  final String title;
  final String? hint;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// As [SettingLine.searchId].
  final String? searchId;

  @override
  /// One control for a screen reader: the switch is read with its title
  /// and hint, not as a nameless toggle beside them.
  Widget build(BuildContext context) => MergeSemantics(
    child: SettingLine(
      title: title,
      hint: hint,
      searchId: searchId,
      trailing: MTSwitch(value: value, onChanged: onChanged),
    ),
  );
}
