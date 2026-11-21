import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

/// The summary tab while there is no card to show: a glyph, what is
/// missing, and what can be done about it. Each state names its own cure;
/// none is a spinner without end.
class SummaryFrame extends StatelessWidget {
  const SummaryFrame({
    super.key,
    required this.title,
    required this.message,
    this.icon = MTIcons.summary,
    this.warn = false,
    this.note,
    this.progress,
    this.busy = false,
    this.actions = const [],
  });

  final String title;
  final String message;
  final MTIconData icon;

  /// A failure: the glyph in the error colour.
  final bool warn;

  /// A quieter line under the message, such as the model to be asked.
  final String? note;

  /// How far a card being made is, from 0 to 1, when it is made in parts;
  /// a request in one piece has no steps to show, so [busy] turns instead.
  final double? progress;
  final bool busy;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MTSpace.md,
        vertical: MTSpace.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MTIcon(
            icon,
            size: MTSpace.xxl + MTSpace.md,
            color: warn ? p.err : p.ink3,
          ),
          const SizedBox(height: MTSpace.md),
          Text(title, textAlign: TextAlign.center, style: text.titleSmall),
          const SizedBox(height: MTSpace.xs),
          if (message.isNotEmpty)
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          if (note case final note?) ...[
            const SizedBox(height: MTSpace.xs),
            Text(
              note,
              textAlign: TextAlign.center,
              style: text.labelSmall?.copyWith(color: p.ink3),
            ),
          ],
          if (busy && progress == null) ...[
            const SizedBox(height: MTSpace.md),
            const MTSpinner(),
          ],
          if (progress case final progress?) ...[
            const SizedBox(height: MTSpace.md),
            SizedBox(
              width: MTSpace.xxl * 5,
              child: MTProgressBar(value: progress),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: MTSpace.md),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: MTSpace.md,
              runSpacing: MTSpace.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

/// A quiet action in the accent's ink: the panel's "Regenerate", "Edit",
/// "Settings". [dim] for the secondary one beside it.
class SummaryLink extends StatelessWidget {
  const SummaryLink({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.dim = false,
  });

  final String label;
  final VoidCallback onTap;
  final MTIconData? icon;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final color = dim ? p.ink2 : p.accentInk;
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: MTSpace.sm),
        visualDensity: VisualDensity.compact,
      ),
      icon: icon == null
          ? const SizedBox.shrink()
          : MTIcon(icon!, size: MTSpace.lg, color: color),
      label: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
