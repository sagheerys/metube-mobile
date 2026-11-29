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
    required this.question,
    required this.answer,
    required this.onCite,
  });

  final String question;
  final AskAnswer answer;
  final void Function(AskCitation citation) onCite;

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
        for (final s in answer.sentences)
          Padding(
            padding: const EdgeInsets.only(bottom: MTSpace.xxs),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: MTSpace.xxs,
              runSpacing: MTSpace.xxs,
              children: [
                Text(
                  s.text,
                  textDirection: mtTextDirectionOf(
                    s.text,
                    Directionality.of(context),
                  ),
                  style: body,
                ),
                for (final n in s.citations)
                  if (byNumber[n] case final c?)
                    AskCiteChip(citation: c, onTap: () => onCite(c)),
                if (s.fromModel) _FromModel(label: l.askFromModel),
              ],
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
