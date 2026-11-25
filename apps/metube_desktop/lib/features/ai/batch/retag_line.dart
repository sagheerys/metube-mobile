import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/auto_tag_runner.dart';
import '../../../data/ai/batch_plan.dart';
import '../../../data/ai/provider_data.dart';
import '../ai_failure_text.dart';

/// A "tag the clips again" asked from this place: how far, a way to stop
/// it, and once it ends how it ended, until the user closes the line.
/// Nothing when it was asked from somewhere else, or not at all.
class RetagLine extends ConsumerWidget {
  const RetagLine({super.key, required this.where, required this.gap});

  final BatchWhere where;
  final EdgeInsets gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final work = ref.watch(autoTagWorkProvider);
    if (work.scope != where.scope) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final worker = ref.read(autoTagWorkProvider.notifier);
    final local =
        ref.watch(aiProviderStateProvider).valueOrNull?.settings?.local ??
        false;
    final failure = work.failure;
    final title = work.running
        ? l.batchRetagLine(work.done, work.total)
        : failure != null
        ? l.batchLineStopped(aiFailureTextFor(l, failure, local: local))
        : work.paused
        ? l.batchRetagStopped(work.done, work.total)
        : l.batchRetagDone(work.done, work.total);
    return Padding(
      padding: gap,
      child: DecoratedBox(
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
                    if (work.running) ...[
                      const SizedBox(height: MTSpace.xs),
                      MTProgressBar(
                        value: work.total == 0 ? 0 : work.done / work.total,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: MTSpace.md),
              if (work.running)
                MTLinkButton(label: l.batchStop, onPressed: worker.pause)
              else
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                  onPressed: worker.dismissRetag,
                  icon: MTIcon(MTIcons.close, size: 16, color: p.ink3),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
