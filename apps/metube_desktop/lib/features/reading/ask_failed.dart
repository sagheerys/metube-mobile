import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../router.dart';
import '../ai/ai_failure_text.dart';

/// A question that got no answer: why, said plainly, and the way on:
/// try again, or the provider's page where the fix is.
class AskFailed extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final atProvider = switch (failure.kind) {
      AiFailureKind.keyRejected ||
      AiFailureKind.outOfCredit ||
      AiFailureKind.modelUnavailable => true,
      AiFailureKind.blockedBySetting =>
        failure.blockedBy == AiBlockedBy.monthlyCap,
      _ => false,
    };
    // A private clip is not a failure to try again: its text stays home.
    final again = failure.kind != AiFailureKind.blockedBySetting;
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
          actionLabel: atProvider
              ? l.aiSummaryProviderPage
              : again
              ? l.aiUnfinishedRetry
              : null,
          onAction: atProvider
              ? () => GoRouter.of(context).go(EmberSettingsPane.provider.route)
              : again
              ? onRetry
              : null,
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
