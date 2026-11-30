import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../router.dart';
import '../ai/ai_failure_text.dart';
import '../ai/other_model.dart';

/// What a failed question offers: the provider's page where its fix is,
/// another model (one refused to answer), asking again, or nothing (a
/// private clip's text stays home).
enum AskFix { provider, model, retry, none }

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
  // Asking the same model again would be refused the same way.
  AiFailureKind.refused => AskFix.model,
  _ => AskFix.retry,
};

/// A question that got no answer: why, said plainly, and the way on:
/// try again, or the provider's page where the fix is.
class AskFailed extends ConsumerWidget {
  const AskFailed({
    super.key,
    required this.question,
    required this.failure,
    required this.onRetry,
  });

  final String question;
  final AiFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final fix = askFixFor(failure);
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
          message: aiFailureText(l, failure),
          actionLabel: switch (fix) {
            AskFix.provider => l.aiSummaryProviderPage,
            AskFix.model => l.aiChooseOtherModel,
            AskFix.retry => l.aiUnfinishedRetry,
            AskFix.none => null,
          },
          onAction: switch (fix) {
            AskFix.provider => () => GoRouter.of(
              context,
            ).go(EmberSettingsPane.provider.route),
            AskFix.model => () async {
              if (await chooseOtherModel(context, ref, AiTask.questions)) {
                onRetry();
              }
            },
            AskFix.retry => onRetry,
            AskFix.none => null,
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: MTLinkButton(
            label: l.aiCopyErrorDetails,
            onPressed: () {
              unawaited(
                Clipboard.setData(
                  ClipboardData(
                    text: [
                      failure.kind.name,
                      ?failure.code,
                      ?failure.message,
                    ].join(' · '),
                  ),
                ),
              );
              showMTNotice(context, message: l.aiErrorDetailsCopied);
            },
          ),
        ),
      ],
    );
  }
}
