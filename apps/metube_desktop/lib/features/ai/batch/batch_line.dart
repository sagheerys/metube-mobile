import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/batch_jobs.dart';
import '../../../data/ai/batch_plan.dart';
import '../../../data/ai/provider_data.dart';
import '../../settings/provider/provider_usage.dart' show editMonthlyCap;
import '../ai_failure_text.dart';
import 'batch_button.dart';
import 'retag_line.dart';

/// A batch's line under the heading of the place it was asked from: how
/// far, pause or go on, stop the rest; once it ends, how it ended, until
/// the user closes it. Nothing when no batch was asked from here.
class BatchLine extends ConsumerWidget {
  const BatchLine({
    super.key,
    required this.where,
    required this.clips,
    this.gap = const EdgeInsets.only(bottom: MTSpace.sm),
  });

  final BatchWhere where;

  /// Around each line, so a place with no batch keeps its layout as it was.
  final EdgeInsets gap;

  /// The place's clips, for "do the rest" after a trial.
  final List<LibraryItem> clips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(batchJobsProvider);
    final mine = [
      for (final v in state.views)
        if (v.batch.scope == where.scope) v,
    ];
    return Column(
      children: [
        for (final v in mine)
          Padding(
            padding: gap,
            child: _Line(view: v, stop: state.stop, where: where, clips: clips),
          ),
        RetagLine(where: where, gap: gap),
      ],
    );
  }
}

class _Line extends ConsumerWidget {
  const _Line({
    required this.view,
    required this.stop,
    required this.where,
    required this.clips,
  });

  final BatchView view;
  final AiQueueStop? stop;
  final BatchWhere where;
  final List<LibraryItem> clips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final jobs = ref.read(batchJobsProvider.notifier);
    final local =
        ref.watch(aiProviderStateProvider).valueOrNull?.settings?.local ??
        false;
    final b = view.batch;
    final c = view.counts;
    final summary = b.task == BatchTask.summary.job;
    final ended = c.finished;
    final halted = !ended && stop != null;
    final title = ended
        ? b.trial
              ? l.batchTrialDone(c.done, c.total)
              : l.batchDone(c.done, c.total)
        : halted
        ? l.batchLineStopped(
            aiFailureTextFor(
              l,
              AiFailure(stop!.kind, blockedBy: stop!.blockedBy),
              local: local,
            ),
          )
        : b.paused
        ? l.batchLinePaused(c.done, c.total)
        : summary
        ? l.batchLineSummary(c.done, c.total)
        : l.batchLineTranslate(c.done, c.total);
    final note = ended
        ? c.notDone > 0
              ? l.batchDoneMissed(c.notDone)
              : null
        : b.paused || halted
        ? l.batchLinePausedNote
        : l.batchLineRunningNote;
    final actions = <Widget>[
      if (ended && b.trial)
        MTLinkButton(
          label: l.batchTrialRest,
          onPressed: () async {
            await jobs.dismiss(b.id);
            if (!context.mounted) return;
            await runBatchFlow(
              context,
              ref,
              summary ? BatchTask.summary : BatchTask.translation,
              where,
              clips,
            );
          },
        ),
      // Going on would only stop again at the cap: raising it is the way.
      if (halted && stop?.blockedBy == AiBlockedBy.monthlyCap)
        MTLinkButton(
          label: l.aiCapRaise,
          onPressed: () => unawaited(editMonthlyCap(context, ref)),
        )
      else if (halted)
        MTLinkButton(
          label: l.batchResume,
          onPressed: () => unawaited(jobs.resumeQueue()),
        )
      else if (!ended)
        MTLinkButton(
          label: b.paused ? l.batchResume : l.batchPause,
          onPressed: () => unawaited(jobs.pause(b.id, paused: !b.paused)),
        ),
      if (!ended)
        MTLinkButton(
          label: l.batchStop,
          onPressed: () => unawaited(jobs.stop(b.id)),
        ),
      if (ended)
        IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonLabel,
          onPressed: () => unawaited(jobs.dismiss(b.id)),
          icon: MTIcon(MTIcons.close, size: 16, color: p.ink3),
        ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(MTCorners.desktop.card),
        border: Border.all(
          color: p.line2,
          width: MTThemeX.of(context).hairline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MTSpace.md,
          vertical: MTSpace.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: text.titleSmall),
                  if (!ended) ...[
                    const SizedBox(height: MTSpace.xs),
                    MTProgressBar(value: c.total == 0 ? 0 : c.done / c.total),
                  ],
                  if (note != null) ...[
                    const SizedBox(height: MTSpace.xs),
                    Text(note, style: text.bodySmall?.copyWith(color: p.ink3)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: MTSpace.md),
            Wrap(
              spacing: MTSpace.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }
}
