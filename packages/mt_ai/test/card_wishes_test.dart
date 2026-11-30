import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/card_fixture.dart';
import 'support/provider_fixture.dart';

/// The user's own wishes on a card: its length and instructions go with
/// the request, are kept on the card, and "show the instructions" shows
/// exactly what was sent.
void main() {
  late Directory dir;
  late ArtifactStore store;
  final t = homelabClip();
  final clip = homelabCard(t);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('wishes');
    store = ArtifactStore(Directory('${dir.path}/results'));
  });
  tearDown(() => dir.delete(recursive: true));

  (String system, String user) sentOf(FakeTransport transport) {
    final messages = transport.lastBody['messages']! as List;
    return (
      (messages.first as Map)['content'] as String,
      (messages.last as Map)['content'] as String,
    );
  }

  test('**the guard**: a long card with instructions is asked as one, kept '
      'with both, and its instructions read back as they were sent', () async {
    final m = cardMaker([providerReply('deepseek_card_ar')], store: store);
    const wishes = CardWishes(
      length: CardLength.long,
      extra: '  Focus on the commands and tools.  ',
    );
    final card = await m.maker.make(
      clip: clip,
      transcript: t,
      language: 'ar',
      wishes: wishes,
    );
    final (system, user) = sentOf(m.transport);
    expect(system, contains('at most 7 sentences'));
    expect(system, contains('at most 8 key points'));
    expect(
      user,
      contains("The user's own instructions: Focus on the commands and tools."),
    );

    final saved = await store.read(ArtifactId('card', clip.canonicalUrl, 'ar'));
    final kept = ClipCard.fromJson(saved!.data)!;
    expect(kept.basis.length, CardLength.long);
    expect(kept.basis.extra, 'Focus on the commands and tools.');
    expect(card.basis.length, CardLength.long);

    final shown = cardInstructionsUsed(kept, language: 'ar');
    expect(shown, startsWith(system));
    expect(
      shown,
      endsWith("The user's own instructions: Focus on the commands and tools."),
    );
  });

  test('**the guard**: names to keep are sent as written, cut at their '
      'limit, and not at all when blank', () async {
    final m = cardMaker([providerReply('deepseek_card_ar')], store: store);
    await m.maker.make(
      clip: clip,
      transcript: t,
      language: 'ar',
      wishes: const CardWishes(terms: '  RAG, Claude Code  '),
    );
    final (_, user) = sentOf(m.transport);
    expect(
      user,
      contains('Names to keep exactly as written: RAG, Claude Code'),
    );
    final long = CardWishes(terms: 'n' * (CardWishes.termsLimit + 40));
    expect(long.termsSent, hasLength(CardWishes.termsLimit));
    expect(const CardWishes(terms: '  ').termsSent, isNull);
  });

  test('a short card asks for fewer sentences and points', () async {
    final m = cardMaker([providerReply('deepseek_card_ar')], store: store);
    await m.maker.make(
      clip: clip,
      transcript: t,
      language: 'ar',
      wishes: const CardWishes(length: CardLength.short),
    );
    final (system, user) = sentOf(m.transport);
    expect(system, contains('at most 2 sentences'));
    expect(system, contains('at most 3 key points'));
    expect(user, isNot(contains("The user's own instructions")));
  });

  test('instructions past the limit are cut, and blank ones are not sent', () {
    final long = CardWishes(extra: 'a' * (CardWishes.extraLimit + 50));
    expect(long.extraSent, hasLength(CardWishes.extraLimit));
    expect(const CardWishes(extra: '   ').extraSent, isNull);
  });

  test('a card from before lengths were kept reads as it did', () {
    final old = ClipCard.fromJson({
      'summary': 'An older card.',
      'basis': {'source': 'captions', 'language': 'en'},
    })!;
    expect(old.basis.length, isNull);
    expect(old.basis.extra, isNull);
    expect(
      cardInstructionsUsed(old, language: 'en'),
      contains('at most 4 sentences'),
    );
    // And what a newer one adds survives a round trip.
    final now = ClipCard.fromJson(
      ClipCard(
        summary: 'x',
        basis: const CardBasis(
          source: 'captions',
          language: 'en',
          length: CardLength.short,
          extra: 'Be brief.',
        ),
      ).toJson(),
    )!;
    expect(now.basis.length, CardLength.short);
    expect(now.basis.extra, 'Be brief.');
  });

  test('an edited card keeps how it was asked', () {
    const card = ClipCard(
      summary: 'x',
      basis: CardBasis(
        source: 'captions',
        language: 'en',
        length: CardLength.long,
        extra: 'Be brief.',
      ),
    );
    final edited = card.copyWith(summary: 'y');
    expect(edited.basis.length, CardLength.long);
    expect(edited.basis.extra, 'Be brief.');
  });
}
