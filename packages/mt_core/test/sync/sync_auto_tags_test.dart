import 'dart:convert';

import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

import 'released/sync_snapshot_2_7_1.dart' as released;

const _a = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';

SyncSnapshot _device(
  String id, {
  Map<String, Map<String, Stamped<Map<String, Object?>>>> autoTags = const {},
  Map<String, Map<String, Stamped<bool>>> rejections = const {},
  Map<String, Stamped<Map<String, Object?>>> vocab = const {},
}) => SyncSnapshot(
  deviceId: id,
  deviceKind: 'ember',
  tags: {
    _a: {'travel': Stamped(true, 3)},
  },
  autoTags: autoTags,
  autoTagRejections: rejections,
  autoTagVocab: vocab,
);

Stamped<Map<String, Object?>> _on(double c, int at) =>
    Stamped({'c': c, 'from': 'title'}, at);

void main() {
  group('the AI tags in the sync file', () {
    test('travel, and a file without them reads as none', () {
      final mine = _device(
        'ember-a',
        autoTags: {
          _a: {'s:tech': _on(0.9, 5)},
        },
        rejections: {
          _a: {'s:news': Stamped(true, 6)},
        },
        vocab: {
          's:tech': Stamped({'name': 'Tech', 'starter': 'tech'}, 4),
        },
      );
      final back = SyncSnapshot.decode(mine.encode())!;
      expect(back.autoTags, mine.autoTags);
      expect(back.autoTagRejections, mine.autoTagRejections);
      expect(back.autoTagVocab, mine.autoTagVocab);
      final none = _device('ember-a').encode();
      expect(none, isNot(contains('autoTag')));
      expect(SyncSnapshot.decode(none)!.autoTags, isEmpty);
    });

    test('**the guard**: the released 2.7.1 reader skips them and keeps '
        'the rest', () {
      final text = _device(
        'ember-a',
        autoTags: {
          _a: {'s:tech': _on(0.9, 5)},
        },
        rejections: {
          _a: {'s:news': Stamped(true, 6)},
        },
        vocab: {
          's:tech': Stamped({'name': 'Tech'}, 4),
        },
      ).encode();
      expect(text, contains('autoTagVocab'));
      final old = released.SyncSnapshot.decode(text);
      expect(old, isNotNull);
      expect(old!.deviceId, 'ember-a');
      expect(old.tags[_a]!['travel']!.value, isTrue);
    });

    test('a tag put on by each device survives, and the later change '
        'wins, either way round', () {
      final a = _device(
        'ember-a',
        autoTags: {
          _a: {'s:tech': _on(0.9, 5), 's:music': _on(0.7, 5)},
        },
      );
      final b = _device(
        'phone-b',
        autoTags: {
          _a: {
            's:news': _on(0.8, 6),
            's:music': const Stamped<Map<String, Object?>>.removed(9),
          },
        },
        rejections: {
          _a: {'s:music': Stamped(true, 9)},
        },
      );
      for (final m in [SyncMerge.merge(a, b), SyncMerge.merge(b, a)]) {
        expect(
          m.autoTags[_a]!.keys,
          unorderedEquals(['s:tech', 's:music', 's:news']),
        );
        expect(m.autoTags[_a]!['s:music']!.removed, isTrue);
        expect(m.autoTagRejections[_a]!['s:music']!.value, isTrue);
      }
    });

    test('an old removal is forgotten like any other', () {
      final s = _device(
        'ember-a',
        autoTags: {
          _a: {
            's:tech': _on(0.9, 1),
            's:news': const Stamped<Map<String, Object?>>.removed(1),
          },
        },
      );
      final pruned = SyncMerge.prune(s, now: 1 + 91 * 24 * 60 * 60 * 1000);
      expect(pruned.autoTags[_a]!.keys, ['s:tech']);
    });
  });

  group("on this device's storage", () {
    test('read from and written back to their own keys', () async {
      final store = MemoryKeyValueStore();
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      await store.setString(
        AutoTagKeys.index,
        jsonEncode({
          _a: {
            's:tech': {
              'at': 5,
              'v': {'c': 0.9, 'from': 'text'},
            },
          },
        }),
      );
      final read = await local.read(deviceId: 'ember-a', deviceKind: 'ember');
      expect(read.autoTags[_a]!['s:tech']!.value, {'c': 0.9, 'from': 'text'});

      final changed = await local.apply(
        read.copyWith(
          autoTagVocab: {
            's:tech': Stamped({'name': 'Tech'}, 4),
          },
        ),
      );
      expect(changed, isTrue);
      final vocab = jsonDecode((await store.getString(AutoTagKeys.vocab))!);
      expect(vocab['s:tech']['v']['name'], 'Tech');
      expect(await store.getString('tags_index'), isNot(contains('s:tech')));
    });

    test('a device that never had them gains no key from a sync', () async {
      final store = MemoryKeyValueStore();
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      final read = await local.read(deviceId: 'ember-a', deviceKind: 'ember');
      await local.apply(read);
      for (final key in AutoTagKeys.all) {
        expect(await store.getString(key), isNull, reason: key);
      }
    });
  });

  group('a backup taken in', () {
    test('carries them, merged by their stamps', () async {
      final phone = MemoryKeyValueStore();
      await phone.setString(
        AutoTagKeys.index,
        jsonEncode({
          _a: {
            's:tech': {
              'at': 9,
              'v': {'c': 0.9, 'from': 'title'},
            },
          },
        }),
      );
      final text = await BackupMerge.exportShared(
        phone,
        now: DateTime.utc(2026, 11, 23),
      );
      expect(text, contains(AutoTagKeys.index));

      final ember = MemoryKeyValueStore();
      await ember.setString(
        AutoTagKeys.index,
        jsonEncode({
          _a: {
            's:tech': {'at': 4, 'removed': true},
            's:news': {
              'at': 4,
              'v': {'c': 0.7, 'from': 'title'},
            },
          },
        }),
      );
      final result = await BackupMerge(
        store: ember,
        mutex: PrefsMutex(),
      ).mergeFrom(text);
      expect(result.autoTagged, 1);
      expect(result.changedNothing, isFalse);
      final merged = jsonDecode((await ember.getString(AutoTagKeys.index))!);
      expect(merged[_a]['s:tech']['at'], 9);
      expect(merged[_a]['s:news']['v']['c'], 0.7);
    });
  });
}
