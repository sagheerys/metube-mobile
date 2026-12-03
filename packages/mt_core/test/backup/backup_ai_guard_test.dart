import 'dart:convert';

import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

/// A plain backup can come from someone else, and the AI settings decide
/// where a clip's titles and transcripts go: a restore may only make the AI
/// more careful.
void main() {
  late MemoryKeyValueStore store;
  late BackupService service;

  setUp(() {
    store = MemoryKeyValueStore();
    service = BackupService(
      store: store,
      secrets: MemorySecretStore(),
      mutex: PrefsMutex(),
      variant: 'super',
    );
  });

  String planted(Map<String, Object> prefs) => jsonEncode({
    'app': 'MTF',
    'variant': 'super',
    'version': 3,
    'prefs': prefs,
  });

  Map<String, Object> s(String v) => {'t': 's', 'v': v};
  Map<String, Object> b(bool v) => {'t': 'b', 'v': v};

  final privateHome = PrivateList.encode({
    PrivateList.folderKey('Family'): const Stamped(true, 1),
  });

  test('**the guard**: a planted file cannot name the AI provider, turn '
      '"stop all AI" off, empty the private list or switch on the '
      'automatic work', () async {
    const mine = '{"template":"deepseek"}';
    await store.setString('ai_provider', mine);
    await store.setString('ember_ai_provider', mine);
    await store.setBool('ai_off', true);
    await store.setString(PrivateList.prefsKey, privateHome);

    await service.importFromString(
      planted({
        'ai_provider': s('{"template":"other","base":"https://x.example"}'),
        'ember_ai_provider': s('{"template":"other"}'),
        'ai_budget_tokens': {'t': 'i', 'v': 999999999},
        'ai_off': b(false),
        PrivateList.prefsKey: s('{}'),
        'ember_auto_tags_on': b(true),
        'ember_ai_folder_rules': s('[{"folder":"*"}]'),
        'super_auto_tags_here': b(true),
        'super_translate_on': b(true),
        'super_hear_on': b(true),
        'ember_link_whole': b(true),
        'ai_screen_send': b(true),
        'library_compact_view': b(true),
      }),
    );

    expect(await store.getString('ai_provider'), mine);
    expect(await store.getString('ember_ai_provider'), mine);
    expect(await store.get('ai_budget_tokens'), isNull);
    expect(await store.getBool('ai_off'), isTrue);
    expect(
      PrivateList.of(
        PrivateList.decode(await store.getString(PrivateList.prefsKey)),
      ).folders,
      {'Family'},
    );
    for (final key in [
      'ember_auto_tags_on',
      'ember_ai_folder_rules',
      'super_auto_tags_here',
      'super_translate_on',
      'super_hear_on',
      'ember_link_whole',
      'ai_screen_send',
    ]) {
      expect(await store.get(key), isNull, reason: key);
    }
    // The rest of the file still restores.
    expect(await store.getBool('library_compact_view'), isTrue);
  });

  test(
    'a restore may turn "stop all AI" on and add to the private list',
    () async {
      await store.setBool('ember_ai_off', false);
      await store.setString(PrivateList.prefsKey, privateHome);

      await service.importFromString(
        planted({
          'ember_ai_off': b(true),
          PrivateList.prefsKey: s(
            PrivateList.encode({
              PrivateList.tagKey('Quran'): const Stamped(true, 5),
              PrivateList.folderKey('Family'): const Stamped<bool>.removed(9),
            }),
          ),
        }),
      );

      expect(await store.getBool('ember_ai_off'), isTrue);
      final list = PrivateList.of(
        PrivateList.decode(await store.getString(PrivateList.prefsKey)),
      );
      expect(list.folders, {'Family'}, reason: 'a removal is not restored');
      expect(list.tags, {'Quran'});
    },
  );

  test(
    'the backup itself carries no provider and no automatic switch',
    () async {
      await store.setString('ai_provider', '{"template":"deepseek"}');
      await store.setString('ember_ai_prices', '{}');
      await store.setBool('ember_translate_on', true);
      await store.setBool('ai_off', true);
      await store.setString(PrivateList.prefsKey, privateHome);
      await store.setString('server_url', 'https://metube.example.com');

      final prefs =
          (jsonDecode(await service.exportToString()) as Map)['prefs'] as Map;

      expect(prefs.keys, isNot(contains('ai_provider')));
      expect(prefs.keys, isNot(contains('ember_ai_prices')));
      expect(prefs.keys, isNot(contains('ember_translate_on')));
      expect(prefs.keys, containsAll(['ai_off', PrivateList.prefsKey]));
      expect(prefs.keys, contains('server_url'));
    },
  );
}
