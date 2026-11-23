import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

import 'support/card_fixture.dart';

/// A card made from what the screen showed, alone or with what was said.
void main() {
  final t = homelabClip();
  final clip = homelabCard(t);

  ScreenText screen(List<(int, String)> lines) => ScreenText(
    canonicalUrl: t.canonicalUrl,
    readAt: DateTime.utc(2026, 11, 23),
    lines: [
      for (final (s, text) in lines) ScreenLine(Duration(seconds: s), text),
    ],
  );

  final shown = screen([
    (4, '1. harsh gradients'),
    (4, '2. lucide icons'),
    (40, 'restic backup /mnt/tank/data'),
  ]);

  test('the lines read off one frame are one paragraph, marked as shown, '
      'in time order among what was said', () {
    final pack = cardPack(transcript: t, screen: shown);
    final screenOnes = [
      for (final p in pack.paragraphs)
        if (p.text.startsWith(screenMark)) p,
    ];
    expect(screenOnes.map((p) => p.text), [
      '$screenMark 1. harsh gradients · 2. lucide icons',
      '$screenMark restic backup /mnt/tank/data',
    ]);
    final starts = [for (final p in pack.paragraphs) p.start];
    expect(starts, [...starts]..sort());
    // Nothing said is lost to the screen.
    expect(
      pack.paragraphs.where((p) => !p.text.startsWith(screenMark)).length,
      TextPack.of(t.segments).paragraphs.length,
    );
  });

  test('**the guard**: without screen text the print is the one cards '
      'kept before, so no card turns stale by this change', () {
    expect(
      cardTextPrint(transcript: t),
      printOfText(TextPack.of(t.segments).whole.text),
    );
    expect(
      cardTextPrint(transcript: t, screen: shown),
      isNot(cardTextPrint(transcript: t)),
    );
  });

  Artifact made(ClipCard card, String print) => Artifact(
    id: ArtifactId(ClipCard.kind, t.canonicalUrl, 'en'),
    model: 'deepseek-flash',
    createdAt: DateTime.utc(2026, 11, 23),
    data: card.toJson(),
    textPrint: print,
  );

  ClipCard cardFrom(CardBasis basis) =>
      ClipCard(summary: 'A list of tells.', basis: basis);

  test('**the guard**: a card made with the screen is stale once the screen '
      'text is deleted; one made from speech alone ignores the screen', () {
    final both = cardFrom(
      const CardBasis(source: 'captions', language: 'en', screen: true),
    );
    final a = made(both, cardTextPrint(transcript: t, screen: shown));
    expect(cardTextChanged(a, both, transcript: t, screen: shown), isFalse);
    expect(cardTextChanged(a, both, transcript: t), isTrue);

    final said = cardFrom(const CardBasis(source: 'captions', language: 'en'));
    final b = made(said, cardTextPrint(transcript: t));
    expect(cardTextChanged(b, said, transcript: t, screen: shown), isFalse);
  });

  test('a card from the screen alone stays fresh when speech is written '
      'down later, and is not stale with nothing left to remake it from', () {
    final alone = cardFrom(
      const CardBasis(source: CardBasis.fromScreen, language: 'und'),
    );
    expect(alone.basis.screen, isTrue);
    final a = made(alone, cardTextPrint(screen: shown));
    expect(cardTextChanged(a, alone, transcript: t, screen: shown), isFalse);
    expect(cardTextChanged(a, alone), isFalse);
  });

  test('**the guard**: a clip with only screen text is summarised from it, '
      'the model told what the marked lines are', () async {
    final m = cardMaker([
      chatAnswer(
        cardAnswer(
          points: [
            {'at': '0:04', 'text': 'Harsh gradients and Lucide icons.'},
          ],
          mentions: [
            {'name': 'Lucide', 'kind': 'tool', 'at': '0:04', 'url': null},
          ],
        ),
      ),
    ]);
    final card = await m.maker.make(clip: clip, screen: shown, language: 'en');
    expect(card.basis.source, CardBasis.fromScreen);
    expect(card.basis.screen, isTrue);
    expect(card.points.single.at, const Duration(seconds: 4));
    expect(card.mentions.single.evidence, MentionEvidence.screen);
    final messages = m.transport.lastBody['messages']! as List;
    final system = (messages.first as Map)['content'] as String;
    final user = (messages.last as Map)['content'] as String;
    expect(system, contains('were read off the video'));
    expect(user, contains('$screenMark 1. harsh gradients'));
    expect(
      cardInstructionsUsed(card, language: 'en'),
      contains('were read off the video'),
    );
  });

  test('**the guard**: with both, what was said and what was shown go in '
      'one request, and only a name never said is marked as shown', () async {
    final m = cardMaker([
      chatAnswer(
        cardAnswer(
          mentions: [
            {'name': 'restic', 'kind': 'tool', 'at': '0:00', 'url': null},
            {'name': 'Lucide', 'kind': 'tool', 'at': '0:04', 'url': null},
          ],
        ),
      ),
    ]);
    final card = await m.maker.make(
      clip: clip,
      transcript: t,
      screen: shown,
      language: 'en',
    );
    expect(card.basis.source, t.source);
    expect(card.basis.screen, isTrue);
    final evidence = {for (final x in card.mentions) x.name: x.evidence};
    expect(evidence, {
      'restic': MentionEvidence.spoken,
      'Lucide': MentionEvidence.screen,
    });
    final user =
        ((m.transport.lastBody['messages']! as List).last as Map)['content']
            as String;
    expect(user, contains('$screenMark restic backup'));
    expect(user, contains(t.segments.first.text.trim().split(' ').first));
  });

  test('a card asked without the screen says nothing of it', () async {
    final m = cardMaker([chatAnswer(cardAnswer())]);
    final card = await m.maker.make(
      clip: clip,
      transcript: t,
      screen: screen(const []),
      language: 'en',
    );
    expect(card.basis.screen, isFalse);
    expect(card.basis.toJson().containsKey('screen'), isFalse);
    final system =
        ((m.transport.lastBody['messages']! as List).first as Map)['content']
            as String;
    expect(system, isNot(contains('were read off the video')));
  });
}
