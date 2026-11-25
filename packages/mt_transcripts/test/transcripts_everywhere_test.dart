import 'dart:io';

import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

Transcript _t(String id, {String language = 'en'}) => Transcript(
  canonicalUrl: 'https://www.youtube.com/watch?v=$id',
  language: language,
  source: 'captions',
  fetchedAt: DateTime.utc(2026, 10, 25),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 3),
      text: 'Hello',
    ),
  ],
);

void main() {
  late Directory root;
  late TranscriptStore store;
  late TranscriptsGone gone;

  setUp(() {
    root = Directory.systemTemp.createTempSync('mt_everywhere_');
    store = TranscriptStore(root);
    gone = TranscriptsGone(store: MemoryKeyValueStore(), mutex: PrefsMutex());
  });
  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  test('**the guard**: a clip deleted takes every language of its own with '
      'it, marked for the other devices, and no other clip', () async {
    await store.write(_t('aaa'));
    await store.write(_t('aaa', language: 'ar'));
    await store.write(_t('bbb'));
    final removed = await store.removeEverywhere({
      _t('aaa').canonicalUrl,
    }, gone);
    expect(removed, hasLength(2));
    expect(await store.readFor(_t('aaa').canonicalUrl), isEmpty);
    expect(await store.read(_t('bbb').canonicalUrl, 'en'), isNotNull);
    expect((await gone.since()).keys, {
      TranscriptStore.nameFor(_t('aaa').canonicalUrl, 'en'),
      TranscriptStore.nameFor(_t('aaa').canonicalUrl, 'ar'),
    });
  });

  test('**the guard**: "delete every transcript" marks each for the other '
      'devices; an import taken back beats the mark', () async {
    await store.write(_t('aaa'));
    await store.write(_t('bbb'));
    expect(await store.clearEverywhere(gone), 2);
    expect(await store.readFor(_t('aaa').canonicalUrl), isEmpty);
    expect(await gone.since(), hasLength(2));
    await TranscriptsEverywhere.takeBack([_t('aaa')], gone);
    expect((await gone.since()).keys, {
      TranscriptStore.nameFor(_t('bbb').canonicalUrl, 'en'),
    });
  });

  test('**the guard**: "fetch it again" lifts the deletion of the '
      "clip's languages it names and no other", () async {
    final url = _t('aaa').canonicalUrl;
    await store.write(_t('aaa'));
    await store.write(_t('aaa', language: 'ar'));
    await store.write(_t('bbb'));
    await store.removeEverywhere({url, _t('bbb').canonicalUrl}, gone);
    expect(
      TranscriptsEverywhere.goneLanguages(await gone.since(), url, [
        'ar',
        'en',
        'fr',
      ]),
      ['ar', 'en'],
    );
    await TranscriptsEverywhere.allowAgain(url, ['en'], gone);
    final since = await gone.since();
    expect(TranscriptsEverywhere.goneLanguages(since, url, ['ar', 'en']), [
      'ar',
    ]);
    expect(
      since.containsKey(TranscriptStore.nameFor(_t('bbb').canonicalUrl, 'en')),
      isTrue,
    );
  });
}
