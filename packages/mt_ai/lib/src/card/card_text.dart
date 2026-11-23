import 'package:mt_transcripts/mt_transcripts.dart';

import '../store/artifact_store.dart';
import '../text/text_pack.dart';
import 'clip_card.dart';

/// The words that open a paragraph read off the screen in what is sent.
/// The instructions tell the model what they mean, so what was only shown
/// is not taken for something said.
const screenMark = 'On screen:';

/// What the screen showed, as paragraphs to send: the lines read off one
/// frame make one paragraph, from that frame's second to the next one's.
List<PackedParagraph> screenParagraphs(ScreenText? screen) {
  if (screen == null) return const [];
  final byFrame = <Duration, List<String>>{};
  for (final line in screen.lines) {
    final text = line.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isNotEmpty) (byFrame[line.at] ??= []).add(text);
  }
  final starts = byFrame.keys.toList()..sort();
  return [
    for (final (i, at) in starts.indexed)
      (
        start: at,
        end: i + 1 < starts.length
            ? starts[i + 1]
            : at + const Duration(seconds: 3),
        text: '$screenMark ${byFrame[at]!.join(' · ')}',
      ),
  ];
}

/// What a card is made from, packed as it is sent: what was said, what the
/// screen showed, or both in time order.
TextPack cardPack({Transcript? transcript, ScreenText? screen}) => TextPack.of(
  transcript?.segments ?? const [],
  extra: screenParagraphs(screen),
);

/// The print a card keeps of the text it was made from. Without screen
/// text it is the print cards had before screen text could go with them.
String cardTextPrint({Transcript? transcript, ScreenText? screen}) =>
    printOfText(cardPack(transcript: transcript, screen: screen).whole.text);

/// Whether [card] was made from a text other than the clip's now: what was
/// said was replaced or switched, or what the screen showed was read again
/// or deleted. A card with nothing left to be made again from is not
/// called stale: asking again could only fail. Where screens are never
/// read ([screenKnown] false, the phone), a card made with one cannot be
/// checked, and is not called stale either.
bool cardTextChanged(
  Artifact artifact,
  ClipCard card, {
  Transcript? transcript,
  ScreenText? screen,
  bool screenKnown = true,
}) {
  final made = artifact.textPrint;
  if (made == null) return false;
  final basis = card.basis;
  if (basis.screen && !screenKnown) return false;
  final said = basis.spoken ? transcript : null;
  final shown = basis.screen ? screen : null;
  if (basis.spoken && (said == null || said.isEmpty)) return false;
  if (!basis.spoken && (shown == null || shown.isEmpty)) return false;
  return made != cardTextPrint(transcript: said, screen: shown);
}

/// [card] with each name the screen showed and no one said marked as seen
/// on screen, so the reader knows where to look for it.
ClipCard markShownMentions(
  ClipCard card, {
  Transcript? transcript,
  required ScreenText screen,
}) {
  final said = SearchText.fold(
    [for (final s in transcript?.segments ?? const []) s.text].join(' '),
  );
  final shown = SearchText.fold(
    [for (final l in screen.lines) l.text].join(' '),
  );
  return card.copyWith(
    mentions: [
      for (final m in card.mentions)
        if (m.evidence == MentionEvidence.spoken &&
            shown.contains(SearchText.fold(m.name)) &&
            !said.contains(SearchText.fold(m.name)))
          CardMention(
            name: m.name,
            kind: m.kind,
            evidence: MentionEvidence.screen,
            at: m.at,
            url: m.url,
          )
        else
          m,
    ],
  );
}
