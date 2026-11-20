import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

const _day = 24 * 60 * 60 * 1000;

SyncSnapshot _device(
  String id, {
  Map<String, Stamped<bool>> private = const {},
  int aiErasedAt = 0,
}) => SyncSnapshot(
  deviceId: id,
  deviceKind: 'ember',
  private: private,
  aiErasedAt: aiErasedAt,
);

void main() {
  group('the private list', () {
    test('a folder or a tag in it covers the clip', () {
      const list = PrivateList(folders: {'Talks'}, tags: {'Work'});
      expect(list.covers(folder: 'Talks'), isTrue);
      expect(list.covers(folder: 'Kids', tags: ['Work']), isTrue);
      expect(list.covers(folder: 'Kids', tags: ['Music']), isFalse);
      expect(list.covers(), isFalse);
      expect(PrivateList.empty.covers(folder: 'Talks'), isFalse);
    });

    test('a change stamps what was added and what was taken out', () {
      final first = PrivateList.change(
        const {},
        const PrivateList(folders: {'Talks'}, tags: {'Work'}),
        10,
      );
      final second = PrivateList.change(
        first,
        const PrivateList(folders: {'Talks', 'Private'}),
        20,
      );
      expect(second['folder:Talks'], Stamped(true, 10));
      expect(second['folder:Private'], Stamped(true, 20));
      expect(second['tag:Work'], const Stamped<bool>.removed(20));
      expect(
        PrivateList.of(second).folders,
        unorderedEquals(['Talks', 'Private']),
      );
      expect(PrivateList.of(second).tags, isEmpty);
    });

    test('round-trips, and damaged entries read as nothing', () {
      final entries = {
        'folder:Talks': Stamped(true, 5),
        'tag:Work': const Stamped<bool>.removed(7),
      };
      expect(PrivateList.decode(PrivateList.encode(entries)), entries);
      for (final bad in [null, '', '{', '[]', '{"folder:x": {"at": "1"}}']) {
        expect(PrivateList.decode(bad), isEmpty, reason: bad);
      }
    });
  });

  group('in the sync file', () {
    test('travels, and an older file without it reads as none', () {
      final mine = _device(
        'ember-a',
        private: {'folder:Talks': Stamped(true, 5)},
        aiErasedAt: 99,
      );
      final back = SyncSnapshot.decode(mine.encode())!;
      expect(back.private, mine.private);
      expect(back.aiErasedAt, 99);
      final old = SyncSnapshot.decode(_device('ember-a').encode())!;
      expect(old.private, isEmpty);
      expect(old.aiErasedAt, 0);
      expect(_device('ember-a').encode(), isNot(contains('private')));
    });

    test('the later change wins, either way round', () {
      final a = _device(
        'ember-a',
        private: {'folder:Talks': Stamped(true, 5)},
        aiErasedAt: 50,
      );
      final b = _device(
        'phone-b',
        private: {'folder:Talks': const Stamped<bool>.removed(9)},
        aiErasedAt: 70,
      );
      for (final m in [SyncMerge.merge(a, b), SyncMerge.merge(b, a)]) {
        expect(m.private['folder:Talks']!.removed, isTrue);
        expect(m.aiErasedAt, 70);
      }
    });

    test('an old removal is forgotten like any other', () {
      final s = _device(
        'ember-a',
        private: {
          'tag:Work': const Stamped<bool>.removed(1),
          'folder:Talks': Stamped(true, 1),
        },
      );
      final pruned = SyncMerge.prune(s, now: 1 + 91 * _day);
      expect(pruned.private.keys, ['folder:Talks']);
    });
  });

  group("on this device's storage", () {
    test('read from and written back to its keys', () async {
      final store = MemoryKeyValueStore();
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      await store.setString(
        PrivateList.prefsKey,
        PrivateList.encode({'folder:Talks': Stamped(true, 5)}),
      );
      final read = await local.read(deviceId: 'ember-a', deviceKind: 'ember');
      expect(read.private.keys, ['folder:Talks']);
      expect(read.aiErasedAt, 0);

      final changed = await local.apply(
        read.copyWith(
          private: {
            'folder:Talks': Stamped(true, 5),
            'tag:Work': Stamped(true, 8),
          },
          aiErasedAt: 40,
        ),
      );
      expect(changed, isTrue);
      final again = PrivateList.of(
        PrivateList.decode(await store.getString(PrivateList.prefsKey)),
      );
      expect(again.tags, ['Work']);
      expect(await store.getInt(SyncLocal.aiErasedKey), 40);
    });

    test('an older erase time never replaces a newer one', () async {
      final store = MemoryKeyValueStore();
      await store.setInt(SyncLocal.aiErasedKey, 90);
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      final read = await local.read(deviceId: 'ember-a', deviceKind: 'ember');
      await local.apply(read.copyWith(aiErasedAt: 40));
      expect(await store.getInt(SyncLocal.aiErasedKey), 90);
    });

    test('a device that never had a list does not count a change', () async {
      final store = MemoryKeyValueStore();
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      final read = await local.read(deviceId: 'ember-a', deviceKind: 'ember');
      await local.apply(read);
      expect(await store.getString(PrivateList.prefsKey), isNull);
    });
  });
}
