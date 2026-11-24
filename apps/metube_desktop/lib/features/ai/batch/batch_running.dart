import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/batch_jobs.dart';
import '../../../data/ai/batch_plan.dart';
import '../../settings/simple_panes.dart';
import 'batch_dialog.dart';

/// "Running now" on the provider page: every batch not yet finished, from
/// wherever it was asked, with its pause and its stop. Nothing when none.
class BatchRunning extends ConsumerWidget {
  const BatchRunning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final jobs = ref.read(batchJobsProvider.notifier);
    final open = [
      for (final v in ref.watch(batchJobsProvider).views)
        if (!v.counts.finished) v,
    ];
    if (open.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: MTSpace.md, bottom: MTSpace.xs),
          child: Text(
            l.batchRunningNow,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        for (final v in open)
          SettingLine(
            title: _title(l, v.batch),
            value: v.batch.paused
                ? l.batchLinePaused(v.counts.done, v.counts.total)
                : l.batchProgress(v.counts.done, v.counts.total),
            trailing: Wrap(
              spacing: MTSpace.sm,
              children: [
                MTLinkButton(
                  label: v.batch.paused ? l.batchResume : l.batchPause,
                  onPressed: () => unawaited(
                    jobs.pause(v.batch.id, paused: !v.batch.paused),
                  ),
                ),
                MTLinkButton(
                  label: l.batchStop,
                  onPressed: () => unawaited(jobs.stop(v.batch.id)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static String _title(MTLocalizations l, AiBatch b) {
    final where = batchWhereName(l, (scope: b.scope, label: b.label));
    return b.task == BatchTask.summary.job
        ? l.batchTitleSummary(where)
        : l.batchTitleTranslate(where, mtSpokenLanguageName(b.language));
  }
}
