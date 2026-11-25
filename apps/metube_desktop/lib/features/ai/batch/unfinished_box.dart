import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/batch_jobs.dart';
import '../../../data/ai/provider_data.dart';
import '../ai_failure_text.dart';

/// The head of the provider page, when there is something to answer: the
/// automatic work waiting past the day's cap, and what did not finish,
/// grouped by why, each group with what mends it. A queue a provider
/// stopped says so here too. Nothing when all is well.
class UnfinishedBox extends ConsumerWidget {
  const UnfinishedBox({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(aiUnfinishedProvider).valueOrNull;
    if (found == null) return const SizedBox.shrink();
    final l = context.mtl;
    final jobs = ref.read(batchJobsProvider.notifier);
    final local =
        ref.watch(aiProviderStateProvider).valueOrNull?.settings?.local ??
        false;
    String why(AiFailure f) => aiFailureTextFor(l, f, local: local);
    final stop = found.stop;
    // A stop by the user's own setting is told where the setting is: the
    // switch at the top of the page, the cap under its bar.
    final providerStop = stop != null && stop.blockedBy == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (found.held > 0)
          _Box(
            title: l.aiHeldTitle,
            rows: [
              _Row(l.aiHeldValue(found.held), [
                MTLinkButton(
                  label: l.aiHeldSkip,
                  onPressed: () => unawaited(jobs.skipHeld()),
                ),
                MTLinkButton(
                  label: l.aiHeldRun,
                  onPressed: () => unawaited(jobs.approveHeld()),
                ),
              ]),
            ],
          ),
        if (providerStop || found.problems.isNotEmpty)
          _Box(
            title: l.aiUnfinishedTitle,
            rows: [
              if (providerStop)
                _Row(l.aiQueueStopped(why(AiFailure(stop.kind))), [
                  MTLinkButton(
                    label: l.aiQueueResume,
                    onPressed: () => unawaited(jobs.resumeQueue()),
                  ),
                ]),
              for (final MapEntry(key: kind, value: list)
                  in found.problems.entries)
                _Row(l.aiUnfinishedRow(list.length, why(AiFailure(kind))), [
                  MTLinkButton(
                    label: l.aiUnfinishedRetry,
                    onPressed: () => unawaited(jobs.retry(kind)),
                  ),
                  MTLinkButton(
                    label: l.aiUnfinishedSkip,
                    onPressed: () => unawaited(jobs.skip(kind)),
                  ),
                  if (list.first.failureDetails case final details?)
                    MTLinkButton(
                      label: l.aiCopyErrorDetails,
                      onPressed: () => unawaited(
                        Clipboard.setData(ClipboardData(text: details)),
                      ),
                    ),
                ]),
            ],
          ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.accentSoft,
          borderRadius: BorderRadius.circular(MTCorners.desktop.card),
          border: Border.all(color: p.accent.withValues(alpha: 0.4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(MTSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  MTIcon(MTIcons.alert, size: 16, color: p.accent),
                  const SizedBox(width: MTSpace.sm),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              ...rows,
            ],
          ),
        ),
      ),
    );
  }
}

/// One reason and its answers. The answers sit under the sentence, so a
/// narrow window or a large text keeps both whole.
class _Row extends StatelessWidget {
  const _Row(this.text, this.actions);

  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: MTSpace.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: MTThemeX.of(context).palette.ink),
        ),
        Wrap(spacing: MTSpace.md, children: actions),
      ],
    ),
  );
}
