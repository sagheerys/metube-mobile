import 'dart:convert';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

import 'support/tag_fixture.dart';

const _a = 'https://youtu.be/clip1';
const _b = 'https://youtu.be/clip2';

AutoTag _t(String id, [double c = 0.9]) => AutoTag(id: id, confidence: c);

void main() {
  late MemoryKeyValueStore kv;
  late AutoTagStore store;

  setUp(() async {
    kv = MemoryKeyValueStore();
    store = tagStore(kv);
    await seedWords(store);
  });

  test('**the guard**: the user\'s own tag wins, and the same tag is never '
      'shown twice', () async {
    await store.put(_a, [
      _t('s:tech'),
      _t('s:music'),
    ], from: AutoTagBasis.title);
    final view = await store.read();
    String name(AutoTagWord w) => starterAr[w.starter] ?? w.name;
    expect(view.beside(_a, ['تقنيه'], name).map((t) => t.id), ['s:music']);
  });

  group('a tag the user took off', () {
    test(
      '**the guard**: never comes back, from this device or another',
      () async {
        await store.put(_a, [_t('s:tech')], from: AutoTagBasis.title);
        await store.reject(_a, 's:tech');
        await store.put(_a, [_t('s:tech')], from: AutoTagBasis.text);
        expect((await store.read()).of(_a), isEmpty);

        // Another device, which had not seen the rejection, put it on again
        // later; the sync brought that here.
        final raw = jsonDecode((await kv.getString(AutoTagKeys.index))!) as Map;
        (raw[_a] as Map)['s:tech'] = {
          'at': DateTime.utc(2027).millisecondsSinceEpoch,
          'v': {'c': 0.95, 'from': 'text'},
        };
        await kv.setString(AutoTagKeys.index, jsonEncode(raw));
        expect((await store.read()).of(_a), isEmpty);
      },
    );

    test('stays on the other clips', () async {
      await store.put(_a, [_t('s:tech')], from: AutoTagBasis.title);
      await store.put(_b, [_t('s:tech')], from: AutoTagBasis.title);
      await store.reject(_a, 's:tech');
      expect((await store.read()).urlsWith('s:tech'), [_b]);
    });
  });

  test(
    'an approved tag leaves the AI\'s tags without being rejected',
    () async {
      await store.put(_a, [_t('s:tech')], from: AutoTagBasis.title);
      await store.approved(_a, 's:tech');
      expect((await store.read()).of(_a), isEmpty);
      expect(await kv.getString(AutoTagKeys.rejected), isNull);
    },
  );

  test('a rename reaches every clip and keeps the old name; renamed to '
      'another tag\'s name, the two are one', () async {
    await store.put(_a, [_t('s:tech')], from: AutoTagBasis.title);
    await store.put(_b, [_t('s:ai')], from: AutoTagBasis.title);
    await store.rename('s:tech', 'Computers');
    var view = await store.read();
    expect(view.words['s:tech']!.name, 'Computers');
    expect(view.words['s:tech']!.starter, isNull);
    expect(view.named('تقنية')!.id, 's:tech');

    await store.rename('s:ai', 'computers');
    view = await store.read();
    expect(view.words.containsKey('s:ai'), isFalse);
    expect(view.urlsWith('s:tech'), unorderedEquals([_a, _b]));
    expect(view.named('ذكاء اصطناعي')!.id, 's:tech');
  });

  test(
    '**the guard**: a deleted clip takes its tags with it, so the counts '
    'are of clips that exist, and it is no longer counted as tagged',
    () async {
      await store.put(_a, [_t('s:tech')], from: AutoTagBasis.title);
      await store.put(_b, [_t('s:tech')], from: AutoTagBasis.title);
      await store.reject(_b, 's:music');
      await store.forgetClips([_a]);
      final view = await store.read();
      expect(view.counts()['s:tech'], 1);
      expect(view.urlsWith('s:tech'), [_b]);
      expect((await store.seen()).keys, [_b]);
      // The word stays on the list: other clips still carry it.
      expect(view.words.containsKey('s:tech'), isTrue);
    },
  );

  test('a deleted clip\'s tags leave every synced device, as a removal '
      'that wins over the older tag', () async {
    await store.put(_a, [_t('s:tech')], from: AutoTagBasis.title);
    await store.forgetClips([_a]);
    final raw = jsonDecode((await kv.getString(AutoTagKeys.index))!) as Map;
    final stamp = (raw[_a] as Map)['s:tech'] as Map;
    expect(stamp['removed'], isTrue);
    expect((await store.read()).of(_a), isEmpty);
  });

  test('"remove it from all" takes it off the list and every clip', () async {
    await store.put(_a, [
      _t('s:tech'),
      _t('s:music'),
    ], from: AutoTagBasis.title);
    await store.removeEverywhere('s:tech');
    final view = await store.read();
    expect(view.words.containsKey('s:tech'), isFalse);
    expect(view.of(_a).map((t) => t.id), ['s:music']);
  });

  test('**the guard**: "delete them" takes the AI\'s tags and their list '
      'and nothing else: the user\'s tags and rejections stay', () async {
    await kv.setString(
      'tags_index',
      jsonEncode({
        _a: ['Mine'],
      }),
    );
    await store.put(_a, [
      _t('s:tech'),
      _t('s:music'),
    ], from: AutoTagBasis.title);
    await store.reject(_a, 's:music');
    final before = await kv.getString('tags_index');
    expect(await store.deleteAll(), 1);
    final view = await store.read();
    expect(view.isEmpty, isTrue);
    expect(view.words, isEmpty);
    expect(await kv.getString('tags_index'), before);
    expect(await kv.getString(AutoTagKeys.rejected), contains('s:music'));
    expect(await store.seen(), isEmpty);
  });

  test('"erase everything AI made", here or on another device, takes what '
      'was made before it', () async {
    await store.put(_a, [_t('s:tech')], from: AutoTagBasis.title);
    final made = AiMade(autoTags: store);
    expect((await made.count()).autoTagged, 1);
    await kv.setInt(
      SyncLocal.aiErasedKey,
      DateTime.utc(2027).millisecondsSinceEpoch,
    );
    expect((await store.read()).isEmpty, isTrue);
    expect(await store.seen(), isEmpty);
    await kv.remove(SyncLocal.aiErasedKey);
    expect((await made.erase()).autoTagged, 1);
    expect((await store.read()).isEmpty, isTrue);
  });

  test('what came from another device is untrusted: a name no one could '
      'type, or a confidence out of range, is not shown', () async {
    await kv.setString(
      AutoTagKeys.vocab,
      jsonEncode({
        'w:x': {
          'at': 9,
          'v': {'name': '<script>alert(1)</script>'},
        },
        'evil': {
          'at': 9,
          'v': {'name': 'Fine'},
        },
      }),
    );
    final other = tagStore(kv);
    await seedWords(other);
    await kv.setString(
      AutoTagKeys.index,
      jsonEncode({
        _a: {
          's:tech': {
            'at': DateTime.utc(2027).millisecondsSinceEpoch,
            'v': {'c': 5, 'from': 'text'},
          },
        },
      }),
    );
    final view = await other.read();
    expect(view.words.keys, isNot(anyOf(contains('w:x'), contains('evil'))));
    expect(view.of(_a), isEmpty);
  });

  test('the list holds thirty at most', () async {
    await store.addWords([
      for (var i = 0; i < 40; i++)
        AutoTagWord(id: AutoTagWord.wordId('topic $i'), name: 'topic $i'),
    ]);
    expect((await store.read()).words, hasLength(autoTagVocabMax));
  });
}
