import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/batch_plan.dart';
import '../../../data/ai/provider_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../settings/provider/provider_usage.dart';

/// What the user chose in a batch's dialog.
enum BatchStart { cancel, trial, all }

/// A batch's dialog: how many clips are worked on and how many are left
/// out and why, what it costs, the model, what is left of the month's
/// cap, and a warning when it is large. Nothing starts before an answer.
Future<BatchStart> askBatch(BuildContext context, BatchPlan plan) async =>
    await showEmberDialog<BatchStart>(
      context: context,
      builder: (_) => BatchDialog(plan: plan),
    ) ??
    BatchStart.cancel;

/// The name of where a batch was asked from, inside its title.
String batchWhereName(MTLocalizations l, BatchWhere where) =>
    switch (where.scope.split(':').first) {
      'folder' => l.batchWhereFolder(where.label),
      'list' => l.batchWhereList(where.label),
      _ => l.batchWhereLibrary,
    };

class BatchDialog extends ConsumerWidget {
  const BatchDialog({super.key, required this.plan});

  final BatchPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final state = ref.watch(aiProviderStateProvider).valueOrNull;
    final month = ref.watch(aiUsageProvider).valueOrNull;
    final summary = plan.task == BatchTask.summary;
    final where = batchWhereName(l, plan.where);
    final work = plan.urls.length;
    final price = state?.prices[plan.model];
    final amount = price == null || (state?.settings?.local ?? false)
        ? null
        : (plan.input * price.input + plan.output * price.output) / 1e6;
    final cap = state?.budget.tokens;
    final left = cap == null ? null : cap - (month?.total.tokens ?? 0);
    final skipped = [
      if (plan.had > 0)
        summary
            ? l.batchSkippedHad(plan.had)
            : l.batchSkippedHadLanguage(plan.had),
      if (plan.noText > 0) l.batchSkippedNoText(plan.noText),
      if (plan.private > 0) l.batchSkippedPrivate(plan.private),
    ];
    return AlertDialog(
      title: Text(
        summary
            ? l.batchTitleSummary(where)
            : l.batchTitleTranslate(where, mtSpokenLanguageName(plan.language)),
      ),
      content: SizedBox(
        width: EmberShellSize.smallDialog * 1.4,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BatchFact(
                l.batchClips,
                summary
                    ? l.batchClipsSummary(plan.clips, work)
                    : l.batchClipsTranslate(plan.clips, work),
              ),
              BatchFact(
                l.batchSkipped,
                skipped.isEmpty ? l.batchSkippedNone : skipped.join(' · '),
              ),
              if (work > 0) ...[
                BatchFact(
                  l.batchCost,
                  amount == null
                      ? l.batchCostValue(groupedTokens(plan.tokens))
                      : l.batchCostAmount(
                          groupedTokens(plan.tokens),
                          mtLtrRun('\$${amount.toStringAsFixed(2)}'),
                        ),
                ),
                BatchFact(l.batchModel, mtLtrRun(plan.model)),
                if (left != null)
                  BatchFact(l.batchCap, l.batchCapValue(groupedTokens(left))),
                if (plan.tokens > batchLargeTokens)
                  Padding(
                    padding: const EdgeInsets.only(top: MTSpace.sm),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        borderRadius: BorderRadius.circular(
                          MTCorners.desktop.card,
                        ),
                        border: Border.all(
                          color: p.accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(MTSpace.md),
                        child: Row(
                          children: [
                            MTIcon(MTIcons.alert, size: 16, color: p.accentInk),
                            const SizedBox(width: MTSpace.sm),
                            Expanded(
                              child: Text(
                                l.batchLarge(work),
                                style: text.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: MTSpace.md),
                  child: Text(
                    l.batchOpenNote,
                    style: text.bodySmall?.copyWith(color: p.ink3),
                  ),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(top: MTSpace.sm),
                  child: Text(l.batchNothing, style: text.bodyMedium),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(BatchStart.cancel),
          child: Text(l.cancel),
        ),
        if (work > batchTrialSize)
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(BatchStart.trial),
            child: Text(l.batchTryFive),
          ),
        if (work > 0)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(BatchStart.all),
            child: Text(
              summary ? l.batchGoSummary(work) : l.batchGoTranslate(work),
            ),
          ),
      ],
    );
  }
}

/// One line of a dialog's facts: what, then its answer.
class BatchFact extends StatelessWidget {
  const BatchFact(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MTSpace.xxl * 2,
            child: Text(
              label,
              style: text.labelMedium?.copyWith(color: p.ink2),
            ),
          ),
          const SizedBox(width: MTSpace.sm),
          Expanded(child: Text(value, style: text.bodySmall)),
        ],
      ),
    );
  }
}
