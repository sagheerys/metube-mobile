import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/batch_plan.dart';
import '../../../data/ai/provider_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../settings/provider/provider_pickers.dart';
import '../../settings/provider/provider_usage.dart';

/// What the user chose in a batch's dialog.
enum BatchStart { cancel, trial, all }

/// The answer and the plan as it left the dialog, with the model the user
/// may have chosen there.
typedef BatchAnswer = ({BatchStart start, BatchPlan plan});

/// A batch's dialog: how many clips are worked on and how many are left
/// out and why, what it costs, the model, what is left of the month's
/// cap, and a warning when it is large. Nothing starts before an answer.
Future<BatchAnswer> askBatch(BuildContext context, BatchPlan plan) async =>
    await showEmberDialog<BatchAnswer>(
      context: context,
      builder: (_) => BatchDialog(plan: plan),
    ) ??
    (start: BatchStart.cancel, plan: plan);

/// The name of where a batch was asked from, inside its title.
String batchWhereName(MTLocalizations l, BatchWhere where) =>
    switch (where.scope.split(':').first) {
      // A folder or list named in Latin letters inside an Arabic title
      // put its closing quote on the wrong side: the name is isolated.
      'folder' => l.batchWhereFolder(mtName(where.label)),
      'list' => l.batchWhereList(mtName(where.label)),
      _ => l.batchWhereLibrary,
    };

class BatchDialog extends ConsumerStatefulWidget {
  const BatchDialog({super.key, required this.plan});

  final BatchPlan plan;

  @override
  ConsumerState<BatchDialog> createState() => _BatchDialogState();
}

class _BatchDialogState extends ConsumerState<BatchDialog> {
  late BatchPlan _plan = widget.plan;

  Future<void> _pickModel() async {
    final m = await pickModel(context, current: _plan.model);
    if (m == null || m.isEmpty || !mounted) return;
    setState(() => _plan = _plan.withModel(m));
  }

  void _answer(BatchStart start) =>
      Navigator.of(context).pop((start: start, plan: _plan));

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final plan = _plan;
    final state = ref.watch(aiProviderStateProvider).valueOrNull;
    final month = ref.watch(aiUsageProvider).valueOrNull;
    final local = state?.settings?.local ?? false;
    final summary = plan.task == BatchTask.summary;
    final where = batchWhereName(l, plan.where);
    final work = plan.urls.length;
    final price = state?.prices[plan.model];
    final amount = price == null || local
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
    Widget gap(Widget child) => Padding(
      padding: const EdgeInsets.only(top: MTSpace.sm),
      child: child,
    );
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
                BatchFact(
                  l.batchModel,
                  '',
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BatchModelPill(
                      model: plan.model,
                      onTap: () => unawaited(_pickModel()),
                    ),
                  ),
                ),
                if (left != null)
                  BatchFact(l.batchCap, l.batchCapValue(groupedTokens(left))),
                if (plan.tokens > batchLargeTokens)
                  gap(MTWarningBox(message: l.batchLarge(work))),
                // No monthly cap on an online provider: a batch is where
                // one matters most, so the dialog warns (it does not
                // block) and lets the user set one here in one step.
                if (cap == null && !local)
                  gap(
                    MTWarningBox(
                      message: l.batchNoCap,
                      actionLabel: l.batchSetCap,
                      onAction: () => unawaited(editMonthlyCap(context, ref)),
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
                gap(Text(l.batchNothing, style: text.bodyMedium)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _answer(BatchStart.cancel),
          child: Text(l.cancel),
        ),
        if (work > batchTrialSize)
          OutlinedButton(
            onPressed: () => _answer(BatchStart.trial),
            child: Text(l.batchTryFive),
          ),
        if (work > 0)
          FilledButton(
            onPressed: () => _answer(BatchStart.all),
            child: Text(
              summary ? l.batchGoSummary(work) : l.batchGoTranslate(work),
            ),
          ),
      ],
    );
  }
}

/// One line of a dialog's facts: what, then its answer, or a [child] in
/// its place when the answer is something to change.
class BatchFact extends StatelessWidget {
  const BatchFact(this.label, this.value, {super.key, this.child});

  final String label;
  final String value;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
      child: Row(
        crossAxisAlignment: child == null
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          SizedBox(
            // Wide enough for the longest label, the rule's cap, on one line.
            width: MTSpace.xxl * 3,
            child: Text(
              label,
              style: text.labelMedium?.copyWith(color: p.ink2),
            ),
          ),
          const SizedBox(width: MTSpace.sm),
          Expanded(child: child ?? Text(value, style: text.bodySmall)),
        ],
      ),
    );
  }
}

/// The model, and the way to choose another: a plain pill, since the pill
/// of the toolbars measures its room, which a dialog's content may not.
class BatchModelPill extends StatelessWidget {
  const BatchModelPill({super.key, required this.model, required this.onTap});

  final String model;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final radius = BorderRadius.circular(MTCorners.desktop.box);
    return Material(
      color: p.card,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: MTSpace.md,
            vertical: MTSpace.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: p.line2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  mtLtrRun(model),
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              const SizedBox(width: MTSpace.xs),
              MTIcon(MTIcons.chevronDown, size: 14, color: p.ink3),
            ],
          ),
        ),
      ),
    );
  }
}
