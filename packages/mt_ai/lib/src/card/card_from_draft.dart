import '../link/summary_draft.dart';
import 'card_check.dart';
import 'clip_card.dart';
import 'written_in.dart';

/// [draft], a summary a linked assistant wrote, as the card the app keeps.
/// Checked as a model's answer is, since the request it came in can be
/// written by any program: plain text only, moments within the clip and
/// in order, one point to a moment, one row to a name, and an address kept
/// only when written letter for letter in [sent], the clip's own text.
///
/// Null when nothing of the summary is left, or it is not in [language].
ClipCard? cardFromDraft(
  SummaryDraft draft, {
  required String sent,
  required Duration duration,
  required CardBasis basis,
  required String language,
}) {
  final summary = plainCardText(draft.summary);
  if (summary == null || !writtenIn(summary, language)) return null;
  // A clip whose length is not known is not held to one.
  bool inClip(Duration at) =>
      duration <= Duration.zero || at <= duration + const Duration(seconds: 1);

  final moments = <Duration>{};
  final points = <CardPoint>[
    for (final p in [...draft.points]..sort((a, b) => a.at.compareTo(b.at)))
      if (plainCardText(p.text) case final text?
          when inClip(p.at) && moments.add(p.at))
        (at: p.at, text: text),
  ].take(cardMaxPoints).toList();

  final seen = <String>{};
  final mentions = <CardMention>[
    for (final m in draft.mentions)
      if (plainCardText(m.name) case final name?
          when seen.add(mentionKey(name)))
        CardMention(
          name: name,
          kind: m.kind,
          evidence: MentionEvidence.spoken,
          at: switch (m.at) {
            final at? when inClip(at) => at,
            _ => null,
          },
          url: literalUrl(m.url, sent),
        ),
  ].take(cardMaxMentions).toList();

  return ClipCard(
    summary: summary,
    basis: basis,
    points: points,
    mentions: mentions,
  );
}
