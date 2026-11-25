import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/auto_tag_runner.dart';
import '../../../data/ai/batch_plan.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../settings/provider/provider_usage.dart';
import 'batch_dialog.dart';

/// "Tag the clips again" for a folder, a list or the library: how many,
/// what it costs and what stays, then the run, whose line shows under the
/// place's heading. Nothing is sent before the user says so.
Future<void> runRetagFlow(
  BuildContext context,
  WidgetRef ref,
  BatchWhere where,
  List<LibraryItem> clips,
) async {
  final worker = ref.read(autoTagWorkProvider.notifier);
  final found = await worker.estimateFor(clips);
  if (found == null || !context.mounted) return;
  final go = await showEmberDialog<bool>(
    context: context,
    builder: (_) => RetagDialog(
      where: where,
      clips: found.estimate.clips,
      tokens: found.estimate.tokens,
      private: found.private,
    ),
  );
  if (go != true) return;
  await worker.retag(clips, scope: where.scope);
}

class RetagDialog extends StatelessWidget {
  const RetagDialog({
    super.key,
    required this.where,
    required this.clips,
    required this.tokens,
    required this.private,
  });

  final BatchWhere where;

  /// The clips that would be sent: private ones are left out.
  final int clips;
  final int tokens;
  final int private;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(l.batchRetagTitle(batchWhereName(l, where))),
      content: SizedBox(
        width: EmberShellSize.smallDialog * 1.2,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              clips == 0
                  ? l.batchNothing
                  : l.batchRetagBody(clips, groupedTokens(tokens)),
              style: text.bodyMedium,
            ),
            if (private > 0) ...[
              const SizedBox(height: MTSpace.sm),
              Text(
                '${l.batchSkipped}: ${l.batchSkippedPrivate(private)}',
                style: text.bodySmall,
              ),
            ],
            const SizedBox(height: MTSpace.md),
            Text(
              l.batchRetagKeep,
              style: text.bodySmall?.copyWith(color: p.ink3),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.cancel),
        ),
        if (clips > 0)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.batchRetagGo),
          ),
      ],
    );
  }
}
