import 'dart:convert';
import 'dart:io';

import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

const _a = 'https://www.youtube.com/watch?v=readA';
const _b = 'https://www.youtube.com/watch?v=readB';

Transcript _t(String url, {String language = 'en', String? source}) =>
    Transcript(
      canonicalUrl: url,
      language: language,
      source: source ?? Transcript.captions,
      fetchedAt: DateTime.utc(2026, 11, 27),
      model: source == Transcript.speech ? 'medium' : null,
      segments: [
        TranscriptSegment(
          start: Duration.zero,
          end: const Duration(seconds: 2),
          text: '$url $language',
        ),
      ],
    );

void main() {
  late Directory temp;
  late TranscriptStore store;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('mtf_read_for');
    store = TranscriptStore(Directory('${temp.path}/transcripts'));
  });
  tearDown(() => temp.deleteSync(recursive: true));

  File named(String name) =>
      File('${store.root.path}${Platform.pathSeparator}$name');

  test('**the guard**: a clip\'s texts are read from its own files, and '
      'another clip\'s file is left as it lies', () async {
    await store.write(_t(_a));
    // Another clip's speech under the name such a file had before a
    // source was part of it: a reading of that file would move it.
    final b = _t(_b, source: Transcript.speech);
    final older = TranscriptStore.namesFor(_b, 'en', source: b.source)[1];
    named(older).writeAsStringSync(jsonEncode(b.toJson()));

    final kept = await store.readFor(_a);

    expect(kept.map((t) => t.canonicalUrl), [_a]);
    expect(named(older).existsSync(), isTrue);
    expect(named(TranscriptStore.nameOf(b)).existsSync(), isFalse);
  });

  test('a file whose start does not show its link plainly is read whole, '
      'so the clip\'s text is never passed over', () async {
    store.root.createSync(recursive: true);
    final json = _t(_a).toJson();
    final reordered = {
      'lang': json['lang'],
      'url': json['url'],
      for (final e in json.entries)
        if (e.key != 'lang' && e.key != 'url') e.key: e.value,
    };
    named(TranscriptStore.nameFor(_a, 'en'))
        .writeAsStringSync(jsonEncode(reordered));
    await store.write(_t(_b));

    expect((await store.readFor(_a)).single.canonicalUrl, _a);
    expect((await store.readFor(_b)).single.canonicalUrl, _b);
  });

  test('a text written after a clip was read, here or by another reader of '
      'the folder, is found the next time', () async {
    await store.write(_t(_a));
    await store.write(_t(_b));
    final other = TranscriptStore(store.root);
    expect(await other.readFor(_a), hasLength(1));
    expect(await store.readFor(_a), hasLength(1));

    await store.write(_t(_a, language: 'ar'));
    await store.write(_t(_a, source: Transcript.speech));

    expect(await store.readFor(_a), hasLength(3));
    expect(await other.readFor(_a), hasLength(3));
    expect(await other.readFor(_b), hasLength(1));
  });

  test('a clip link with characters JSON escapes is still told apart from '
      'its file\'s start', () async {
    const odd = 'https://example.com/a"b\\c?x=%22ü';
    await store.write(_t(odd));
    await store.write(_t(_a));

    expect((await store.readFor(odd)).single.canonicalUrl, odd);
    expect((await TranscriptStore(store.root).readFor(odd)), hasLength(1));
  });
}
