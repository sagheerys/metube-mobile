import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

import 'released/sync_snapshot_2_7_1.dart' as released;

SyncSnapshot _device(String id, Map<String, Stamped<bool>> gone) =>
    SyncSnapshot(
      deviceId: id,
      deviceKind: 'phone',
      tags: {
        'u': {'travel': Stamped(true, 3)},
      },
      transcriptsGone: gone,
    );

void main() {
  group('the transcripts deleted, in the sync file', () {
    test('travel, and a file without them reads as none', () {
      final text = _device('phone-a', {'abc.json': Stamped(true, 9)}).encode();
      final back = SyncSnapshot.decode(text)!;
      expect(back.transcriptsGone['abc.json'], Stamped(true, 9));
      expect(_device('phone-a', const {}).encode(), isNot(contains('Gone')));
      expect(
        SyncSnapshot.decode(_device('phone-a', const {}).encode())!
            .transcriptsGone,
        isEmpty,
      );
    });

    test('**the guard**: the released 2.7.1 reader skips them and keeps '
        'the rest', () {
      final text = _device('phone-a', {'abc.json': Stamped(true, 9)}).encode();
      final old = released.SyncSnapshot.decode(text);
      expect(old, isNotNull);
      expect(old!.tags['u']!['travel']!.value, isTrue);
    });

    test('**the guard**: a deletion on one device beats an older copy on '
        'the other; a fetch asked for after it beats the deletion, either '
        'way round', () {
      final phone = _device('phone-a', {'abc.json': Stamped(true, 9)});
      final ember = _device('ember-b', {
        'abc.json': const Stamped<bool>.removed(12),
        'def.json': Stamped(true, 4),
      });
      for (final m in [
        SyncMerge.merge(phone, ember),
        SyncMerge.merge(ember, phone),
      ]) {
        expect(m.transcriptsGone['abc.json']!.removed, isTrue);
        expect(m.transcriptsGone['def.json']!.value, isTrue);
      }
      final older = _device('ember-b', {
        'abc.json': const Stamped<bool>.removed(5),
      });
      expect(
        SyncMerge.merge(phone, older).transcriptsGone['abc.json']!.value,
        isTrue,
      );
    });

    test('a deletion outlives the 90 days removals are kept', () {
      final pruned = SyncMerge.prune(
        _device('phone-a', {
          'old.json': Stamped(true, 1),
          'cleared.json': const Stamped<bool>.removed(1),
        }),
        now: const Duration(days: 365).inMilliseconds,
      );
      expect(pruned.transcriptsGone.keys, ['old.json']);
    });
  });

  group("on this device's storage", () {
    late MemoryKeyValueStore store;
    late TranscriptsGone gone;

    setUp(() {
      store = MemoryKeyValueStore();
      gone = TranscriptsGone(store: store, mutex: PrefsMutex());
    });

    test('marked, read since when, and cleared by a later fetch', () async {
      await gone.mark(['abc.json'], at: DateTime.fromMillisecondsSinceEpoch(9));
      final since = await gone.since();
      expect(since, {'abc.json': 9});
      bool isGone(int fetched) => TranscriptsGone.isGone(
        since,
        'abc.json',
        DateTime.fromMillisecondsSinceEpoch(fetched),
      );
      expect(isGone(5), isTrue);
      expect(isGone(9), isTrue);
      expect(isGone(10), isFalse);
      expect(
        TranscriptsGone.isGone(since, 'other.json', DateTime(2000)),
        isFalse,
      );
      await gone.clear('abc.json', at: DateTime.fromMillisecondsSinceEpoch(12));
      expect(await gone.since(), isEmpty);
      expect((await gone.read())['abc.json']!.removed, isTrue);
    });

    test('clearing a name never deleted leaves nothing behind', () async {
      await gone.clear('abc.json');
      expect(await store.getString(TranscriptsGone.prefsKey), isNull);
    });

    test('read into the sync file and written back from it', () async {
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      await gone.mark(['abc.json'], at: DateTime.fromMillisecondsSinceEpoch(9));
      final read = await local.read(deviceId: 'phone-a', deviceKind: 'phone');
      expect(read.transcriptsGone['abc.json'], Stamped(true, 9));
      final changed = await local.apply(
        read.copyWith(
          transcriptsGone: {
            ...read.transcriptsGone,
            'def.json': Stamped(true, 11),
          },
        ),
      );
      expect(changed, isTrue);
      expect(await gone.since(), {'abc.json': 9, 'def.json': 11});
    });

    test('a device that never deleted one gains no key from a sync', () async {
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      await local.apply(
        await local.read(deviceId: 'phone-a', deviceKind: 'phone'),
      );
      expect(await store.getString(TranscriptsGone.prefsKey), isNull);
    });
  });
}
