import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/ask_data.dart';
import '../../data/ai/provider_data.dart';
import '../../data/library_data.dart';
import '../reading/ask_answer_view.dart';
import '../reading/ask_box.dart' show AskWorking;
import '../reading/ask_failed.dart';
import '../reading/ask_state.dart';
import '../stats/stats_page.dart' show westernDigits;
import 'palette_open.dart';
import 'palette_rows.dart';

/// The question in the palette's words: what follows a leading `?`, or
/// null when the words do not start with one. The Arabic question mark
/// counts too: it is what an Arabic keyboard types on the same key.
String? paletteQuestion(String words) {
  final w = words.trimLeft();
  final asks = w.startsWith('?') || w.startsWith('\u061F');
  return asks ? w.substring(1).trim() : null;
}

/// Keeps the library's conversation while the palette is open, with a
/// question under way in it; it goes when the palette closes.
void watchLibraryQuestion(WidgetRef ref) =>
    ref.watch(askConversationProvider(null));

/// Sends [question] to the library, unless it is empty, the one just
/// answered, or a question is under way.
void askLibrary(WidgetRef ref, String question) {
  final s = ref.read(askConversationProvider(null));
  if (question.isEmpty || s.busy) return;
  if (s.turns.lastOrNull?.question == question) return;
  unawaited(ref.read(askConversationProvider(null).notifier).ask(question));
}

/// Plays the clip a citation rests on from its second, the palette
/// closing first; [closing] runs just before, to name the page to enter.
void openCitation(
  BuildContext context,
  WidgetRef ref,
  AskCitation c, {
  required VoidCallback closing,
}) {
  final items = ref.read(libraryItemsProvider).valueOrNull ?? const [];
  final item = items.where((i) => i.canonicalUrl == c.clip).firstOrNull;
  if (item == null) return;
  final router = GoRouter.of(context);
  closing();
  Navigator.of(context).pop();
  unawaited(playFromMoment(ref, router, item, Duration(seconds: c.atSec)));
}

/// Whether [words] can be asked of the library: some words, and not a
/// command (those start with `>`).
bool asksAbout(String words) => words.isNotEmpty && !words.startsWith('>');

/// About how many thousand tokens one question to the library spends,
/// for the line that offers it: most stop well short of the limit.
int askAboutThousands(AskLimits limits) =>
    (limits.tokens * 0.3 / 1000).round().clamp(1, 99);

/// "Ask your library about this", the palette's last row once words are
/// typed: it costs, so it comes after everything found for free.
class AskLibraryRow extends ConsumerWidget {
  const AskLibraryRow({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final limits =
        (ref.watch(askSettingsProvider).valueOrNull ?? const AskSettings())
            .limits;
    return PaletteRow(
      icon: MTIcons.help,
      selected: selected,
      child: Row(
        children: [
          Flexible(
            child: Text(
              l.askLibraryRow,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: p.ink),
            ),
          ),
          const SizedBox(width: MTSpace.sm),
          Text(
            l.askAbout(askAboutThousands(limits)),
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
  }
}

/// "Ask your library", in the palette once its words start with `?`:
/// before Enter, what is sent, where and about what it costs; then the
/// step it is at; then the answer with its sources numbered, each opening
/// its clip at its second. The conversation goes when the palette closes.
class PaletteAsk extends ConsumerWidget {
  const PaletteAsk({super.key, required this.question, required this.onCite});

  final String question;
  final void Function(AskCitation citation) onCite;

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
    final small = text.labelSmall?.copyWith(color: p.ink3);
    final last = s.turns.lastOrNull;
    final Widget body;
    if (s.busy) {
      body = AskWorking(state: s, steps: limits.steps, onStop: talk.stop);
    } else if (last != null && last.question == question) {
      body = switch (last) {
        AskTurnView(failure: final f?) => AskFailed(
          question: last.question,
          failure: f,
          onRetry: () => unawaited(talk.ask(last.question)),
        ),
        AskTurnView(answer: final a?) => _Answered(
          question: last.question,
          answer: a,
          private: private,
          onCite: onCite,
          onSearchOn: () => unawaited(talk.searchOn()),
        ),
        _ => const SizedBox.shrink(),
      };
    } else {
      final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
      final where = settings == null
          ? ''
          : settings.template.custom
          ? settings.endpoint.host
          : settings.template.name;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.askLibraryHere(mtName(where)),
            style: text.bodyMedium?.copyWith(color: p.ink2),
          ),
          const SizedBox(height: MTSpace.xxs),
          Text(
            mtMetaLine([
              l.askAbout(askAboutThousands(limits)),
              l.askLimitsLine(
                l.askStepsValue(limits.steps),
                westernDigits('${limits.tokens ~/ 1000}'),
              ),
              ?ref.watch(askModelProvider),
            ]),
            style: small,
          ),
          if (private > 0) Text(l.askPrivateBefore(private), style: small),
          const SizedBox(height: MTSpace.xs),
          Text(
            question.isEmpty ? l.askLibraryType : l.askEnterToAsk,
            style: small,
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MTSpace.md,
        MTSpace.xs,
        MTSpace.md,
        MTSpace.md,
      ),
      child: body,
    );
  }
}

/// A library answer: its sentences with numbered citations, the sources
/// under them, what was kept back, and what it cost.
class _Answered extends StatelessWidget {
  const _Answered({
    required this.question,
    required this.answer,
    required this.private,
    required this.onCite,
    required this.onSearchOn,
  });

  final String question;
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
                ? l.askStoppedSteps(westernDigits('${a.steps}'))
                : l.askStoppedTokens,
          ),
          const SizedBox(height: MTSpace.sm),
        ],
        AskAnswerView(
          question: question,
          answer: a,
          onCite: onCite,
          numbered: true,
        ),
        if (a.citations.isNotEmpty) ...[
          const SizedBox(height: MTSpace.sm),
          AskSources(answer: a, onCite: onCite),
        ],
        if (private > 0) ...[
          const SizedBox(height: MTSpace.xs),
          Text(l.askPrivateNotSent(private), style: small),
        ],
        Divider(height: MTSpace.lg, color: p.line),
        Wrap(
          spacing: MTSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              mtMetaLine([
                a.model,
                l.askStepsValue(a.steps),
                l.askTokensUsed(a.tokens),
              ]),
              style: small,
            ),
            if (a.stop != AskStop.none && a.trail != null)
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
