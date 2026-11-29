import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import '../settings/settings_sections.dart';
import '../transcripts/transcript_moment.dart';
import 'ask_answer_view.dart';
import 'ask_data.dart';
import 'ask_parts.dart';
import 'ask_state.dart';
import 'card_data.dart';
import 'provider_data.dart';
import 'provider_parts.dart';

/// About how many thousand tokens one question to the library spends,
/// for the line that offers it: most stop well short of the limit.
int askAboutThousands(AskLimits limits) =>
    (limits.tokens * 0.3 / 1000).round().clamp(1, 99);

/// "Ask your library", opened from the last line of the library's search
/// with its words as the question: what is sent, to whom, what it costs
/// and what is not sent, before the button; then the step it is at; then
/// the answer, its sources numbered, each playing its clip from its
/// second. The conversation goes when the page closes.
class AskLibraryScreen extends ConsumerWidget {
  const AskLibraryScreen({super.key, required this.question});

  final String question;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final s = ref.watch(askConversationProvider(null));
    final talk = ref.read(askConversationProvider(null).notifier);
    final limits =
        (ref.watch(askSettingsProvider).valueOrNull ?? const AskSettings())
            .limits;
    final private = ref.watch(askPrivateCountProvider).valueOrNull ?? 0;
    final local = ref.watch(cardProviderProvider)?.settings.local ?? false;
    final last = s.turns.lastOrNull;
    final asked = s.busy || last != null;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(title: Text(l.askLibraryTitle)),
      body: MTReadableWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            MTSpace.pagePad,
            0,
            MTSpace.pagePad,
            MTSpace.xl + bottom,
          ),
          children: [
            Text(
              question,
              textDirection: mtTextDirectionOf(
                question,
                Directionality.of(context),
              ),
              style: text.titleMedium?.copyWith(
                color: p.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: MTSpace.sm),
            if (s.busy)
              AskWorking(
                state: s,
                steps: limits.steps,
                onStop: talk.stop,
                showQuestion: false,
              )
            else if (last?.failure case final f?)
              AskFailed(
                question: '',
                failure: f,
                local: local,
                onRetry: () => unawaited(talk.ask(question)),
                onProvider: () =>
                    GoRouter.of(context).go(SettingsPane.provider.route),
              )
            else if (last?.answer case final a?)
              _Answered(
                answer: a,
                private: private,
                onCite: (c) => _play(context, ref, c),
                onSearchOn: () => unawaited(talk.searchOn()),
              )
            else
              _Before(limits: limits, private: private),
          ],
        ),
      ),
      bottomNavigationBar: asked
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(MTSpace.pagePad),
              child: FilledButton(
                onPressed: () => unawaited(talk.ask(question)),
                child: Text(l.askTab),
              ),
            ),
    );
  }

  /// The clip a citation rests on, played from its second; the page
  /// closes first, so the player is what the user returns to.
  Future<void> _play(BuildContext context, WidgetRef ref, AskCitation c) async {
    final items = await ref.read(libraryItemsProvider.future);
    final item = items.where((i) => i.canonicalUrl == c.clip).firstOrNull;
    if (item == null || !context.mounted) return;
    final read = ProviderScope.containerOf(context, listen: false).read;
    Navigator.of(context).pop();
    await playFromMoment(context, read, item, Duration(seconds: c.atSec));
  }
}

/// What a question sends, and where, before it is sent.
class _Before extends ConsumerWidget {
  const _Before({required this.limits, required this.private});

  final AskLimits limits;
  final int private;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
    final where = settings == null
        ? ''
        : settings.template.custom
        ? settings.endpoint.host
        : settings.template.name;
    return ProviderCard(
      children: [
        ProviderRow(title: l.askSends, hint: l.askSendsWhat),
        ProviderRow(
          title: l.askSendsTo,
          hint: mtMetaLine([?ref.watch(askModelProvider), where]),
        ),
        ProviderRow(
          title: l.askCost,
          hint: mtMetaLine([
            l.askAbout(askAboutThousands(limits)),
            l.askLimitsLine(
              l.askStepsValue(limits.steps),
              mtWesternDigits('${limits.tokens ~/ 1000}'),
            ),
          ]),
        ),
        if (private > 0)
          ProviderRow(title: l.askNotSent, hint: l.askPrivateBefore(private)),
      ],
    );
  }
}

/// A library answer: its sentences with numbered citations, the sources
/// under them, what was kept back, and what it cost.
class _Answered extends StatelessWidget {
  const _Answered({
    required this.answer,
    required this.private,
    required this.onCite,
    required this.onSearchOn,
  });

  final AskAnswer answer;
  final int private;
  final void Function(AskCitation citation) onCite;

  /// Goes on from what a question stopped at a limit had found.
  final VoidCallback onSearchOn;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final small = text.labelSmall?.copyWith(color: p.ink3);
    final a = answer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a.stop != AskStop.none) ...[
          MTWarningBox(
            message: a.stop == AskStop.steps
                ? l.askStoppedSteps(mtWesternDigits('${a.steps}'))
                : l.askStoppedTokens,
          ),
          const SizedBox(height: MTSpace.sm),
        ],
        AskAnswerView(
          answer: a,
          onCite: onCite,
          numbered: true,
          showQuestion: false,
        ),
        if (a.citations.isNotEmpty) ...[
          const SizedBox(height: MTSpace.md),
          AskSources(answer: a, onCite: onCite),
        ],
        if (private > 0) ...[
          const SizedBox(height: MTSpace.xs),
          Text(l.askPrivateNotSent(private), style: small),
        ],
        Divider(height: MTSpace.xl, color: p.line),
        Text(
          mtMetaLine([
            a.model,
            l.askStepsValue(a.steps),
            l.askTokensUsed(a.tokens),
          ]),
          style: small,
        ),
        Wrap(
          spacing: MTSpace.xs,
          children: [
            if (a.stop != AskStop.none && a.trail != null)
              TextButton(
                onPressed: onSearchOn,
                child: Text(
                  l.askSearchOn(
                    mtWesternDigits('${(a.tokens / 1000).ceil().clamp(1, 99)}'),
                  ),
                ),
              ),
            TextButton.icon(
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: a.text)));
                showMTSnack(context, l.askAnswerCopied);
              },
              icon: const MTIcon(MTIcons.copy, size: 18),
              label: Text(l.aiSummaryCopy),
            ),
            // Back to the search, its words still in the field.
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(l.askAnotherQuestion),
            ),
          ],
        ),
      ],
    );
  }
}
