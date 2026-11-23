import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

/// Searching the cards: their paragraphs and points, and what they name.
void main() {
  const basis = CardBasis(source: 'captions', language: 'ar');
  CardMention named(
    String name,
    int s, {
    MentionKind kind = MentionKind.tool,
  }) => CardMention(
    name: name,
    kind: kind,
    evidence: MentionEvidence.spoken,
    at: Duration(seconds: s),
  );

  final cards = <String, ClipCard>{
    'a': ClipCard(
      summary: 'حلقة عن النسخ الاحتياطي في المختبر المنزلي.',
      basis: basis,
      points: [
        (at: Duration(seconds: 20), text: 'قرص واحد يعني نقطة فشل واحدة'),
        (at: Duration(seconds: 75), text: 'النسخ الليلية بأداة restic'),
      ],
      mentions: [
        named('restic', 75),
        named('TrueNAS', 130),
        named('restic', 300),
      ],
    ),
    'b': ClipCard(
      summary: 'Setting up restic on a NAS, and the first restore.',
      basis: basis,
      mentions: [named('Restic', 12)],
    ),
    'c': ClipCard(
      summary: 'وصفة القهوة السعودية',
      basis: basis,
      mentions: [named('هيل', 40, kind: MentionKind.other)],
    ),
  };

  test('**the guard**: a point is found with its moment, a paragraph '
      'without one, one hit for each clip', () {
    final hits = searchCards(cards, 'restic');
    expect(hits.map((h) => h.canonicalUrl), ['a', 'b']);
    expect(hits[0].place, CardHitPlace.point);
    expect(hits[0].at, const Duration(seconds: 75));
    expect(hits[1].place, CardHitPlace.summary);
    expect(hits[1].at, isNull);
  });

  test('folded as the transcripts are: a word typed without its hamza '
      'finds one written with it, and every word must be there', () {
    // The last word typed ending in alef maqsura instead of its yeh.
    expect(searchCards(cards, 'النسخ الاحتياطى').map((h) => h.canonicalUrl), [
      'a',
    ]);
    expect(searchCards(cards, 'النسخ القهوة'), isEmpty);
  });

  test('**the guard**: a name is listed once however many clips named it, '
      'each clip once at its first moment, the most named first', () {
    final hits = searchMentions(cards, 'RESTIC');
    expect(hits, hasLength(1));
    expect(hits.single.name, 'restic');
    expect(hits.single.kind, MentionKind.tool);
    expect(hits.single.clips, [
      (canonicalUrl: 'a', at: const Duration(seconds: 75)),
      (canonicalUrl: 'b', at: const Duration(seconds: 12)),
    ]);
    final both = searchMentions({
      ...cards,
      'd': ClipCard(
        summary: 'x',
        basis: basis,
        mentions: [named('TrueNAS', 5)],
      ),
    }, 'nas');
    expect(both.map((m) => m.name), ['TrueNAS']);
  });

  test('too short a query searches nothing', () {
    expect(searchCards(cards, ' r '), isEmpty);
    expect(searchMentions(cards, 'r'), isEmpty);
  });
}
