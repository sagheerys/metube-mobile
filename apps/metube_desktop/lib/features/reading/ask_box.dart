import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/ask_data.dart';
import '../../router.dart';
import '../ai/ai_failure_text.dart';
import '../stats/stats_page.dart' show westernDigits;
import 'ask_answer_view.dart';
import 'ask_state.dart';

/// "Ask this clip", under the reading room's header: a question about the
/// clip, answered in place from its own text, each citation playing the
/// clip from its second. Nothing is sent before the user asks, and the
/// limits and model show under the field first.
class AskBox extends ConsumerStatefulWidget {
  const AskBox({
    super.key,
    required this.clip,
    required this.title,
    required this.onCite,
  });

  final String clip;
  final String title;
  final void Function(Duration at) onCite;

  @override
  ConsumerState<AskBox> createState() => _AskBoxState();
}

class _AskBoxState extends ConsumerState<AskBox> {
  final _field = TextEditingController();

  AskConversation get _talk =>
      ref.read(askConversationProvider(widget.clip).notifier);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _send() {
    final q = _field.text.trim();
    if (q.isEmpty) return;
    _field.clear();
    unawaited(_talk.ask(q, clipTitle: widget.title));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final s = ref.watch(askConversationProvider(widget.clip));
    final settings =
        ref.watch(askSettingsProvider).valueOrNull ?? const AskSettings();
    final model = ref.watch(askModelProvider) ?? '';
    final small = text.labelSmall?.copyWith(color: p.ink3);
    final limits = settings.limits;
    return Container(
      margin: const EdgeInsets.only(bottom: MTSpace.lg),
      padding: const EdgeInsets.all(MTSpace.md),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(MTRadius.card),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, turn) in s.turns.indexed) ...[
            _Turn(
              turn: turn,
              last: i == s.turns.length - 1,
              steps: limits.steps,
              onCite: (c) => widget.onCite(Duration(seconds: c.atSec)),
              onSearchOn: () =>
                  unawaited(_talk.searchOn(clipTitle: widget.title)),
              onRetry: () =>
                  unawaited(_talk.ask(turn.question, clipTitle: widget.title)),
            ),
            Divider(height: MTSpace.lg, color: p.line),
          ],
          if (s.busy) ...[
            _Working(state: s, steps: limits.steps, onStop: _talk.stop),
            const SizedBox(height: MTSpace.sm),
          ],
          TextField(
            controller: _field,
            enabled: !s.busy,
            onSubmitted: (_) => _send(),
            textInputAction: TextInputAction.send,
            decoration: InputDecoration(
              hintText: s.turns.isEmpty ? l.askClipField : l.askAnother,
              suffixIcon: IconButton(
                tooltip: l.askClipField,
                onPressed: s.busy ? null : _send,
                icon: const MTIcon(MTIcons.upload),
              ),
            ),
          ),
          const SizedBox(height: MTSpace.xxs),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.turns.isEmpty
                      ? mtMetaLine([
                          l.askLimitsLine(
                            l.askStepsValue(limits.steps),
                            westernDigits('${limits.tokens ~/ 1000}'),
                          ),
                          ?(model.isEmpty ? null : mtName(model)),
                        ])
                      : l.askNotKept,
                  style: small,
                ),
              ),
              if (s.turns.isNotEmpty && !s.busy)
                MTLinkButton(label: l.askClear, onPressed: _talk.clear),
            ],
          ),
        ],
      ),
    );
  }
}

/// A question being answered: its words, the step it is at, and a way to
/// stop it.
class _Working extends StatelessWidget {
  const _Working({
    required this.state,
    required this.steps,
    required this.onStop,
  });

  final AskConversationState state;
  final int steps;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final step = state.step;
    final n = westernDigits('${state.stepNumber}');
    final of = westernDigits('$steps');
    final line = switch (step?.kind) {
      AskStepKind.search => l.askStepSearch(n, of, mtName(step!.query ?? '')),
      AskStepKind.read => l.askStepRead(n, of, askClock(step!.atSec ?? 0)),
      null => l.askThinking,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            MTLinkButton(label: l.askStop, onPressed: onStop),
          ],
        ),
        const SizedBox(height: MTSpace.xxs),
        MTProgressBar(
          value: steps == 0
              ? 0
              : (state.stepNumber / steps).clamp(0, 1).toDouble(),
        ),
      ],
    );
  }
}

/// One finished turn: its answer with what it cost, or why it failed.
class _Turn extends StatelessWidget {
  const _Turn({
    required this.turn,
    required this.last,
    required this.steps,
    required this.onCite,
    required this.onSearchOn,
    required this.onRetry,
  });

  final AskTurnView turn;
  final bool last;
  final int steps;
  final void Function(AskCitation c) onCite;
  final VoidCallback onSearchOn;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final f = turn.failure;
    if (f != null) {
      return _Failed(question: turn.question, failure: f, onRetry: onRetry);
    }
    final a = turn.answer!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a.stop != AskStop.none) ...[
          MTWarningBox(
            message: a.stop == AskStop.steps
                ? l.askStoppedSteps(westernDigits('$steps'))
                : l.askStoppedTokens,
          ),
          const SizedBox(height: MTSpace.sm),
        ],
        AskAnswerView(question: turn.question, answer: a, onCite: onCite),
        const SizedBox(height: MTSpace.xs),
        Row(
          children: [
            Expanded(
              child: Text(
                mtMetaLine([
                  mtName(a.model),
                  l.askStepsValue(a.steps),
                  l.askTokensUsed(a.tokens),
                ]),
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
            ),
            if (last && a.stop != AskStop.none && a.trail != null)
              MTLinkButton(
                label: l.askSearchOn(
                  westernDigits('${(a.tokens / 1000).ceil().clamp(1, 99)}'),
                ),
                onPressed: onSearchOn,
              ),
            MTLinkButton(
              label: l.aiSummaryCopy,
              icon: MTIcons.copy,
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: a.text)));
                showMTNotice(
                  context,
                  message: l.askAnswerCopied,
                  icon: MTIcons.copy,
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// A question that got no answer: why, said plainly, and the way on:
/// try again, or the provider's page where the fix is.
class _Failed extends StatelessWidget {
  const _Failed({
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
        Text(
          question,
          style: text.titleSmall?.copyWith(
            color: p.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: MTSpace.xs),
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
