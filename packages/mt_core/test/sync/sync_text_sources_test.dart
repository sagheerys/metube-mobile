import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

import 'released/sync_snapshot_2_7_1.dart' as released;

const _url = 'https://www.youtube.com/watch?v=src1';

SyncSnapshot _device(String id, Map<String, Stamped<String>> chosen) =>
    SyncSnapshot(
      deviceId: id,
      deviceKind: 'phone',
      tags: {
        'u': {'travel': Stamped(true, 3)},
      },
      textSources: chosen,
    );

void main() {
  final key = TextSources.keyOf(_url, 'en');

  group('the source chosen for a clip, in the sync file', () {
    test('travels, and a file without it reads as none', () {
      final text = _device('phone-a', {key: Stamped('asr', 9)}).encode();
      expect(SyncSnapshot.decode(text)!.textSources[key], Stamped('asr', 9));
      expect(
        _device('phone-a', const {}).encode(),
        isNot(contains('textSources')),
      );
    });

    test('**the guard**: the released 2.7.1 reader skips it and keeps the '
        'rest', () {
      final text = _device('phone-a', {key: Stamped('asr', 9)}).encode();
      final old = released.SyncSnapshot.decode(text);
      expect(old, isNotNull);
      expect(old!.tags['u']!['travel']!.value, isTrue);
    });

    test('**the guard**: the later choice wins either way round, a choice '
        'taken back included', () {
      final phone = _device('phone-a', {key: Stamped('asr', 9)});
      final ember = _device('ember-b', {
        key: const Stamped<String>.removed(12),
      });
      for (final m in [
        SyncMerge.merge(phone, ember),
        SyncMerge.merge(ember, phone),
      ]) {
        expect(m.textSources[key]!.removed, isTrue);
      }
      final later = _device('ember-b', {key: Stamped('captions', 15)});
      expect(SyncMerge.merge(phone, later).textSources[key]!.value, 'captions');
    });
  });

  group("on this device's storage", () {
    late MemoryKeyValueStore store;
    late TextSources sources;

    setUp(() {
      store = MemoryKeyValueStore();
      sources = TextSources(store: store, mutex: PrefsMutex());
    });

    test('chosen, read, and taken back', () async {
      await sources.choose(
        _url,
        'en',
        'asr',
        at: DateTime.fromMillisecondsSinceEpoch(9),
      );
      expect(await sources.chosen(), {key: 'asr'});
      await sources.clear(
        _url,
        'en',
        at: DateTime.fromMillisecondsSinceEpoch(12),
      );
      expect(await sources.chosen(), isEmpty);
      expect((await sources.read())[key]!.removed, isTrue);
    });

    test('"prefer AI text" is off until turned on', () async {
      expect(await sources.preferAi(), isFalse);
      await sources.setPreferAi(true);
      expect(await sources.preferAi(), isTrue);
    });

    test('**the guard**: read into the sync file and written back from '
        'it', () async {
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      await sources.choose(
        _url,
        'en',
        'asr',
        at: DateTime.fromMillisecondsSinceEpoch(9),
      );
      final read = await local.read(deviceId: 'phone-a', deviceKind: 'phone');
      expect(read.textSources[key], Stamped('asr', 9));
      final other = TextSources.keyOf(_url, 'ar');
      final changed = await local.apply(
        read.copyWith(
          textSources: {...read.textSources, other: Stamped('translation', 11)},
        ),
      );
      expect(changed, isTrue);
      expect(await sources.chosen(), {key: 'asr', other: 'translation'});
    });

    test('a device that never chose one gains no key from a sync', () async {
      final local = SyncLocal(store: store, mutex: PrefsMutex());
      await local.apply(
        await local.read(deviceId: 'phone-a', deviceKind: 'phone'),
      );
      expect(await store.getString(TextSources.prefsKey), isNull);
    });
  });
}
