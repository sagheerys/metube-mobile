import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'ai_failure_text.dart';
import 'ask_answer_view.dart';
import 'ask_state.dart';

/// A question being answered: its words, the step it is at, and a way to
/// stop it.
class AskWorking extends StatelessWidget {
  const AskWorking({
    super.key,
    required this.state,
    required this.steps,
    required this.onStop,
    this.showQuestion = true,
  });

  final AskConversationState state;
  final int steps;
  final VoidCallback onStop;

  /// False where the question is the page's heading already.
  final bool showQuestion;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final step = state.step;
    final n = mtWesternDigits('${state.stepNumber}');
    final of = mtWesternDigits('$steps');
    final line = switch (step?.kind) {
      AskStepKind.search => l.askStepSearch(n, of, mtName(step!.query ?? '')),
      AskStepKind.read => l.askStepRead(n, of, askClock(step!.atSec ?? 0)),
      null => l.askThinking,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showQuestion)
          Text(
            state.asking ?? '',
            style: text.titleSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        const SizedBox(height: MTSpace.xxs),
        Row(
          children: [
            Expanded(
              child: Text(
                line,
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
            ),
            TextButton(onPressed: onStop, child: Text(l.askStop)),
          ],
        ),
        MTProgressBar(
          value: steps == 0
              ? 0
              : (state.stepNumber / steps).clamp(0, 1).toDouble(),
        ),
      ],
    );
  }
}

/// What a failed question offers: the provider's page where its fix is,
/// asking again, or nothing (a private clip's text stays home).
enum AskFix { provider, retry, none }

/// The way on from [failure]. What only the provider's page can mend
/// (the key, the credit, the model, a cap, today's free requests) leads
/// there: asking again would fail the same way.
AskFix askFixFor(AiFailure failure) => switch (failure.kind) {
  AiFailureKind.keyRejected ||
  AiFailureKind.outOfCredit ||
  AiFailureKind.dailyQuota ||
  AiFailureKind.modelUnavailable ||
  AiFailureKind.notAProvider ||
  AiFailureKind.localModelMissing ||
  AiFailureKind.localModelTooBig => AskFix.provider,
  AiFailureKind.blockedBySetting =>
    failure.blockedBy == AiBlockedBy.monthlyCap ? AskFix.provider : AskFix.none,
  _ => AskFix.retry,
};

/// A question that got no answer: why, said plainly, and the way on:
/// try again, or the provider's page where the fix is.
class AskFailed extends StatelessWidget {
  const AskFailed({
    super.key,
    required this.question,
    required this.failure,
    required this.local,
    required this.onRetry,
    required this.onProvider,
  });

  final String question;
  final AiFailure failure;
  final bool local;
  final VoidCallback onRetry;
  final VoidCallback onProvider;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final fix = askFixFor(failure);
    final atProvider = fix == AskFix.provider;
    final again = fix == AskFix.retry;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Empty where the question is the page's heading already.
        if (question.isNotEmpty) ...[
          Text(
            question,
            style: text.titleSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: MTSpace.xs),
        ],
        MTWarningBox(
          message: aiFailureTextFor(l, failure, local: local),
          actionLabel: atProvider
              ? l.aiSummaryProviderPage
              : again
              ? l.aiUnfinishedRetry
              : null,
          onAction: atProvider
              ? onProvider
              : again
              ? onRetry
              : null,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () {
              unawaited(
                Clipboard.setData(ClipboardData(text: failure.details)),
              );
              showMTSnack(context, l.aiErrorDetailsCopied);
            },
            child: Text(l.aiCopyErrorDetails),
          ),
        ),
      ],
    );
  }
}
