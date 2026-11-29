import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/mt_media.dart' show MTVideoPanel, PlaylistItem;
import 'package:mt_ui/mt_ui.dart';

import '../settings/settings_sections.dart';
import 'ask_answer_view.dart';
import 'ask_data.dart';
import 'ask_parts.dart';
import 'ask_state.dart';
import 'card_data.dart';

/// "Ask" as the transcript sheet's third tab, its citations played with
/// [onMoment] as the transcript's lines are.
Widget Function(ScrollController scroll) askTab(
  String url,
  String title,
  void Function(Duration at) onMoment, {
  bool inSheet = true,
}) =>
    (scroll) => AskPane(
      clip: url,
      title: title,
      onCite: onMoment,
      controller: scroll,
      inSheet: inSheet,
    );

/// "Ask" as a tab beside the audio player on a tablet, after the
/// transcript and the summary; null where questions are not offered.
MTVideoPanel? askPanel(
  ProviderContainer container,
  BuildContext context,
  PlaylistItem item,
  void Function(Duration at) onMoment,
) {
  if (!container.read(askOfferedProvider)) return null;
  return MTVideoPanel(
    icon: MTIcons.help,
    label: context.mtl.askTab,
    builder: (context, _) => Padding(
      // The transcript's own padding, so the tabs line up.
      padding: const EdgeInsets.fromLTRB(
        MTSpace.lg,
        MTSpace.md,
        MTSpace.lg,
        MTSpace.md,
      ),
      child: AskPane(
        clip: item.canonicalUrl,
        title: item.title,
        onCite: onMoment,
        inSheet: false,
      ),
    ),
  );
}

/// "Ask", the transcript sheet's third tab: a question about the clip,
/// answered in place from its own text, each citation playing the clip
/// from its second. Nothing is sent before the user asks, and the limits
/// and model show under the field first.
class AskPane extends ConsumerStatefulWidget {
  const AskPane({
    super.key,
    required this.clip,
    required this.title,
    required this.onCite,
    this.controller,
    this.inSheet = true,
  });

  final String clip;
  final String title;
  final void Function(Duration at) onCite;
  final ScrollController? controller;

  /// In a sheet over the player: leaving for the provider page closes it.
  final bool inSheet;

  @override
  ConsumerState<AskPane> createState() => _AskPaneState();
}

class _AskPaneState extends ConsumerState<AskPane> {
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

  /// The provider page, leaving the sheet first: it sits over the player
  /// in the root navigator, and would stay over Settings otherwise.
  void _openProvider() {
    final router = GoRouter.of(context);
    if (widget.inSheet) Navigator.of(context).pop();
    router.go(SettingsPane.provider.route);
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
    final local = ref.watch(cardProviderProvider)?.settings.local ?? false;
    final small = text.labelSmall?.copyWith(color: p.ink3);
    final limits = settings.limits;
    return ListView(
      controller: widget.controller,
      padding: EdgeInsets.only(bottom: mtSheetBottomPad(context)),
      children: [
        for (final (i, turn) in s.turns.indexed) ...[
          if (turn.failure case final f?)
            AskFailed(
              question: turn.question,
              failure: f,
              local: local,
              onRetry: () =>
                  unawaited(_talk.ask(turn.question, clipTitle: widget.title)),
              onProvider: _openProvider,
            )
          else
            _Turn(
              turn: turn,
              last: i == s.turns.length - 1,
              onCite: (c) => widget.onCite(Duration(seconds: c.atSec)),
              onSearchOn: () =>
                  unawaited(_talk.searchOn(clipTitle: widget.title)),
              onClear: _talk.clear,
            ),
          Divider(height: MTSpace.lg, color: p.line),
        ],
        if (s.busy) ...[
          AskWorking(state: s, steps: limits.steps, onStop: _talk.stop),
          const SizedBox(height: MTSpace.sm),
        ],
        if (ref.watch(askClipKeptProvider(widget.clip)))
          const AskKeptNotice()
        else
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
        if (s.turns.isEmpty)
          Text(
            mtMetaLine([
              l.askLimitsLine(
                l.askStepsValue(limits.steps),
                mtWesternDigits('${limits.tokens ~/ 1000}'),
              ),
              ?(model.isEmpty ? null : model),
            ]),
            style: small,
          ),
        Text(l.askNotKept, style: small),
      ],
    );
  }
}

/// One answered turn: the answer, what it cost, and what can be done
/// with it.
class _Turn extends StatelessWidget {
  const _Turn({
    required this.turn,
    required this.last,
    required this.onCite,
    required this.onSearchOn,
    required this.onClear,
  });

  final AskTurnView turn;
  final bool last;
  final void Function(AskCitation c) onCite;
  final VoidCallback onSearchOn;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final a = turn.answer!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a.stop != AskStop.none) ...[
          MTWarningBox(
            // The limit the question was asked under: settings may have
            // changed since.
            message: a.stop == AskStop.steps
                ? l.askStoppedSteps(mtWesternDigits('${a.steps}'))
                : l.askStoppedTokens,
          ),
          const SizedBox(height: MTSpace.sm),
        ],
        AskAnswerView(question: turn.question, answer: a, onCite: onCite),
        const SizedBox(height: MTSpace.xs),
        Text(
          mtMetaLine([
            a.model,
            l.askStepsValue(a.steps),
            l.askTokensUsed(a.tokens),
          ]),
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
        // Big enough for a thumb, and wrapping at a large text size.
        Wrap(
          spacing: MTSpace.xs,
          children: [
            if (last && a.stop != AskStop.none && a.trail != null)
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
            if (last) TextButton(onPressed: onClear, child: Text(l.askClear)),
          ],
        ),
      ],
    );
  }
}
