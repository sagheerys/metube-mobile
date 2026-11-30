import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

/// Summaries carried in the transcripts file: all of them go out, and an
/// import restores what is missing without replacing anything here.
void main() {
  late Directory dir;
  late ArtifactStore store;
  const url = 'https://www.youtube.com/watch?v=a';
  const other = 'https://www.youtube.com/watch?v=b';

  Artifact summary(String clip, String text) => Artifact(
    id: ArtifactId(ClipCard.kind, clip, 'en'),
    model: 'deepseek-chat',
    createdAt: DateTime.utc(2026, 11, 30),
    data: ClipCard(
      summary: text,
      basis: const CardBasis(source: 'youtube', language: 'en'),
    ).toJson(),
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('summary_bundle');
    store = ArtifactStore(dir);
  });
  tearDown(() => dir.delete(recursive: true));

  test(
    'every summary goes out whole; nothing when there is no store',
    () async {
      await store.write(summary(url, 'Here.'));
      final out = await summariesForBundle(store);
      expect(out, hasLength(1));
      expect(Artifact.fromJson(out.single)!.data['summary'], 'Here.');
      expect(await summariesForBundle(null), isEmpty);
    },
  );

  test('**the guard**: an import adds what is missing and never replaces '
      'a summary kept here', () async {
    await store.write(summary(url, 'Mine.'));
    final added = await importSummaries(store, [
      summary(url, 'From the file.').toJson(),
      summary(other, 'New one.').toJson(),
    ]);
    expect(added, 1);
    final mine = await store.read(ArtifactId(ClipCard.kind, url, 'en'));
    expect(mine!.data['summary'], 'Mine.');
    final restored = await store.read(ArtifactId(ClipCard.kind, other, 'en'));
    expect(restored!.data['summary'], 'New one.');
  });

  test('anything not a readable summary is skipped', () async {
    final notCard = Artifact(
      id: ArtifactId('screen', url, 'en'),
      model: 'm',
      createdAt: DateTime.utc(2026, 11, 30),
      data: const {},
    );
    final added = await importSummaries(store, [
      notCard.toJson(),
      {'broken': true},
      {...summary(other, 'x').toJson(), 'data': <String, Object?>{}},
    ]);
    expect(added, 0);
    expect(await store.readAll().toList(), isEmpty);
    expect(await importSummaries(null, [summary(url, 'x').toJson()]), 0);
  });
}
