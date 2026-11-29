import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../stats/stats_page.dart' show westernDigits;

/// One answered question: the question, its sentences with a chip for each
/// citation that plays the clip from that second, and a mark on what came
/// from the model rather than the clip.
class AskAnswerView extends StatelessWidget {
  const AskAnswerView({
    super.key,
    this.question = '',
    required this.answer,
    required this.onCite,
    this.numbered = false,
    this.showQuestion = true,
  });

  final String question;
  final AskAnswer answer;
  final void Function(AskCitation citation) onCite;

  /// Citations by number, for an answer with its sources listed under it;
  /// otherwise by the second, the clip being the one in view.
  final bool numbered;

  /// False where the question is the page's heading already.
  final bool showQuestion;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final byNumber = {for (final c in answer.citations) c.number: c};
    final body = text.bodyMedium?.copyWith(color: p.ink, height: 1.7);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showQuestion) ...[
          Text(
            question,
            textDirection: mtTextDirectionOf(
              question,
              Directionality.of(context),
            ),
            style: text.titleSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: MTSpace.xs),
        ],
        for (final s in answer.sentences)
          Padding(
            padding: const EdgeInsets.only(bottom: MTSpace.xxs),
            // One run of text, the chips inside it: each stays at the end
            // of its sentence, not alone on a line of its own.
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: s.text),
                  for (final n in s.citations)
                    if (byNumber[n] case final c?) ...[
                      const TextSpan(text: ' '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: AskCiteChip(
                          citation: c,
                          number: numbered,
                          onTap: () => onCite(c),
                        ),
                      ),
                    ],
                  if (s.fromModel) ...[
                    const TextSpan(text: ' '),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: _FromModel(label: l.askFromModel),
                    ),
                  ],
                ],
              ),
              textDirection: mtTextDirectionOf(
                s.text,
                Directionality.of(context),
              ),
              style: body,
            ),
          ),
      ],
    );
  }
}

/// A citation: the second it rests on, which plays the clip from there.
/// With [number], its number in a list of sources instead.
class AskCiteChip extends StatelessWidget {
  const AskCiteChip({
    super.key,
    required this.citation,
    required this.onTap,
    this.number = false,
  });

  final AskCitation citation;
  final VoidCallback onTap;
  final bool number;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MTRadius.badge),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: MTSpace.xs,
            vertical: 1,
          ),
          decoration: BoxDecoration(
            color: p.cardAlt,
            borderRadius: BorderRadius.circular(MTRadius.badge),
            border: Border.all(color: p.line),
          ),
          child: Text(
            number
                ? westernDigits('${citation.number}')
                : askClock(citation.atSec),
            textDirection: TextDirection.ltr,
            style: text.labelSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// `m:ss`, or `h:mm:ss` past an hour, in Western digits.
String askClock(int sec) {
  String two(int n) => n.toString().padLeft(2, '0');
  final text = sec >= 3600
      ? '${sec ~/ 3600}:${two(sec ~/ 60 % 60)}:${two(sec % 60)}'
      : '${sec ~/ 60}:${two(sec % 60)}';
  return westernDigits(text);
}

class _FromModel extends StatelessWidget {
  const _FromModel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MTSpace.xs, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MTRadius.badge),
        border: Border.all(color: p.accent),
      ),
      child: Text(
        label,
        style: text.labelSmall?.copyWith(
          color: p.accentInk,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A library answer's citations as a list: the number its text shows, the
/// clip, the words quoted, and the second, which opens the clip there.
class AskSources extends StatelessWidget {
  const AskSources({super.key, required this.answer, required this.onCite});

  final AskAnswer answer;
  final void Function(AskCitation citation) onCite;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.askSources,
          style: text.labelLarge?.copyWith(
            color: p.ink2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: MTSpace.xxs),
        for (final c in answer.citations)
          InkWell(
            onTap: () => onCite(c),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
              child: Row(
                children: [
                  AskCiteChip(
                    citation: c,
                    number: true,
                    onTap: () => onCite(c),
                  ),
                  const SizedBox(width: MTSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(color: p.ink),
                        ),
                        Text(
                          '«${c.quote}»',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: mtTextDirectionOf(
                            c.quote,
                            Directionality.of(context),
                          ),
                          style: text.labelSmall?.copyWith(color: p.ink3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: MTSpace.sm),
                  AskCiteChip(citation: c, onTap: () => onCite(c)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// In place of the question field for a private clip and a provider on
/// the internet: its text stays here, and why.
class AskKeptNotice extends StatelessWidget {
  const AskKeptNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(MTSpace.sm),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(MTRadius.badge),
        border: Border.all(color: p.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MTIcon(MTIcons.lock, size: 18, color: p.ink2),
          const SizedBox(width: MTSpace.sm),
          Expanded(
            child: Text(
              context.mtl.askPrivateClip,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          ),
        ],
      ),
    );
  }
}
