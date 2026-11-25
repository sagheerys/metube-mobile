import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

const _a = 'https://youtu.be/aaaaaaaaaaa', _b = 'https://youtu.be/bbbbbbbbbbb';

/// A card in [shown] made from the [source] text in [language].
Artifact _card(String url, String shown, String source, String language) =>
    Artifact(
      id: ArtifactId(ClipCard.kind, url, shown),
      model: 'm',
      createdAt: DateTime.utc(2026, 11, 25),
      data: ClipCard(
        summary: 'about it',
        basis: CardBasis(source: source, language: language),
      ).toJson(),
    );

TranscriptEntry _text(String url, String language, String source) =>
    TranscriptEntry(
      canonicalUrl: url,
      language: language,
      source: source,
      fetchedAt: DateTime.utc(2026, 11, 1),
      bytes: 10,
    );

void main() {
  late Directory dir;
  late ArtifactStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('cards_on_text_');
    store = ArtifactStore(Directory('${dir.path}/ai'));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('**the guard**: the cards made from a deleted text go with it, and '
      'none made from another text, clip or the screen', () async {
    await store.write(_card(_a, 'ar', Transcript.speech, 'en'));
    await store.write(_card(_a, 'en', Transcript.speech, 'en'));
    await store.write(_card(_b, 'ar', Transcript.captions, 'en'));
    await store.write(_card(_a, 'fr', Transcript.captions, 'en'));
    await store.write(_card(_b, 'en', CardBasis.fromScreen, 'en'));
    final gone = [_text(_a, 'en', Transcript.speech)];
    expect(await store.cardsOn(gone), hasLength(2));
    expect(await store.removeCardsOn(gone), 2);
    final left = [
      await for (final a in store.readAll()) (a.id.canonicalUrl, a.id.language),
    ];
    expect(left, unorderedEquals([(_b, 'ar'), (_a, 'fr'), (_b, 'en')]));
  });

  test('nothing picked removes nothing', () async {
    await store.write(_card(_a, 'ar', Transcript.speech, 'en'));
    expect(await store.removeCardsOn(const []), 0);
    expect(await store.readAll().length, 1);
  });
}
