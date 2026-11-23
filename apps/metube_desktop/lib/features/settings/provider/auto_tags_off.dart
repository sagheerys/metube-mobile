import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';

/// "Turn off automatic tags": hide them (the default, they come back at
/// no cost) or delete them from every device. Null when cancelled.
Future<bool?> askTurnOff(BuildContext context) =>
    showEmberDialog<bool>(context: context, builder: (_) => const _OffDialog());

class _OffDialog extends StatefulWidget {
  const _OffDialog();

  @override
  State<_OffDialog> createState() => _OffDialogState();
}

class _OffDialogState extends State<_OffDialog> {
  bool _delete = false;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(l.autoTagsOffTitle),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        child: RadioGroup<bool>(
          groupValue: _delete,
          onChanged: (v) => setState(() => _delete = v ?? false),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (value, title, hint) in [
                (false, l.autoTagsHide, l.autoTagsHideHint),
                (true, l.autoTagsDelete, l.autoTagsDeleteHint),
              ])
                RadioListTile<bool>(
                  value: value,
                  dense: true,
                  title: Text(title, style: text.bodyMedium),
                  subtitle: Text(
                    hint,
                    style: text.bodySmall?.copyWith(color: p.ink2),
                  ),
                ),
              const SizedBox(height: MTSpace.sm),
              Text(
                l.autoTagsOffNote,
                style: text.bodySmall?.copyWith(color: p.ink2),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_delete),
          child: Text(l.autoTagsOffGo),
        ),
      ],
    );
  }
}
