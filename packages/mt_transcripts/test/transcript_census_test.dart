import 'dart:io';

import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

Transcript _t(
  String clip,
  String language, {
  String source = Transcript.captions,
  String? model,
  String? from,
  int day = 1,
}) => Transcript(
  canonicalUrl: 'https://youtu.be/$clip',
  language: language,
  source: source,
  model: model,
  from: from,
  fetchedAt: DateTime.utc(2026, 11, day),
  segments: [
    TranscriptSegment(
      start: Duration.zero,
      end: const Duration(seconds: 2),
      text: 'said in $language',
    ),
  ],
);

void main() {
  late Directory dir;
  late TranscriptStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('census_');
    store = TranscriptStore(dir);
  });
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<TranscriptCensus> census({String? language}) async =>
      TranscriptCensus.of(await store.entries().toList(), language: language);

  test('counts each source, its models and its size, the platform '
      'first', () async {
    await store.write(_t('a', 'en'));
    await store.write(_t('b', 'en', source: 'sidecar'));
    await store.write(_t('c', 'ar', source: Transcript.speech, model: 'm1'));
    await store.write(_t('d', 'ar', source: Transcript.speech, model: 'm2'));
    await store.write(_t('e', 'ar', source: Transcript.speech, model: 'm1'));
    await store.write(
      _t('a', 'ar', source: Transcript.translation, model: 'h', from: 'en'),
    );
    final c = await census();
    expect(c.count, 6);
    expect(c.clips, 5);
    expect(c.bytes, greaterThan(0));
    expect(
      [for (final r in c.rows) (r.pick.group, r.count)],
      [
        (Transcript.captions, 2),
        (Transcript.speech, 3),
        (Transcript.translation, 1),
      ],
    );
    final heard = c.rows[1];
    expect(
      [for (final m in heard.models) (m.pick.model, m.count)],
      [('m1', 2), ('m2', 1)],
    );
    expect(c.onlyModelOf(c.rows[2]), 'h');
    expect(c.onlyModelOf(c.rows[0]), isNull);
    expect(c.languages, [('ar', 4), ('en', 2)]);
  });

  test('a language picked narrows the table, not the languages', () async {
    await store.write(_t('a', 'en'));
    await store.write(_t('b', 'ar'));
    final c = await census(language: 'ar');
    expect(c.count, 1);
    expect(c.rows.single.count, 1);
    expect(c.languages.length, 2);
  });

  test('a translation whose source text went reads as an orphan', () async {
    await store.write(
      _t('a', 'ar', source: Transcript.translation, model: 'h', from: 'en'),
    );
    final c = await census();
    expect(c.orphan(c.all.single), isTrue);
    await store.write(_t('a', 'en'));
    final after = await census();
    expect(
      after.orphan(after.all.firstWhere((e) => e.language == 'ar')),
      isFalse,
    );
    final en = after.all.firstWhere((e) => e.language == 'en');
    expect(after.derivedFrom([en]).single.language, 'ar');
  });

  group('deleting what was picked', () {
    late TranscriptsGone gone;

    setUp(() {
      gone = TranscriptsGone(store: MemoryKeyValueStore(), mutex: PrefsMutex());
    });

    test('**the guard**: one model\'s transcripts go, and every other '
        'source and language of the same clips stays', () async {
      await store.write(_t('a', 'en'));
      await store.write(_t('a', 'ar', source: Transcript.speech, model: 'm1'));
      await store.write(_t('b', 'ar', source: Transcript.speech, model: 'm2'));
      final c = await census();
      final picked = c.of(const TranscriptPick.model(Transcript.speech, 'm1'));
      expect(await store.removeEntriesEverywhere(picked, gone), 1);
      final left = await census();
      expect(
        [for (final e in left.all) (e.canonicalUrl, e.language)],
        {('https://youtu.be/a', 'en'), ('https://youtu.be/b', 'ar')},
      );
      expect((await gone.since()).keys, [picked.single.name]);
    });

    test('**the guard**: every machine-made one goes and the platform\'s '
        'all stay', () async {
      await store.write(_t('a', 'en'));
      await store.write(_t('b', 'en', source: 'sidecar'));
      await store.write(_t('c', 'ar', source: Transcript.speech));
      await store.write(
        _t('a', 'ar', source: Transcript.translation, from: 'en'),
      );
      final c = await census();
      expect(await store.removeEntriesEverywhere(c.machineMade, gone), 2);
      final left = await census();
      expect(left.count, 2);
      expect(left.all.every((e) => !e.machineMade), isTrue);
    });

    test('nothing picked deletes nothing and marks nothing', () async {
      await store.write(_t('a', 'en'));
      expect(await store.removeEntriesEverywhere(const [], gone), 0);
      expect((await census()).count, 1);
      expect(await gone.since(), isEmpty);
    });
  });
}
