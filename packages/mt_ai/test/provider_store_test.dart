import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

void main() {
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;
  late AiProviderStore store;

  setUp(() {
    prefs = MemoryKeyValueStore();
    secrets = MemorySecretStore();
    store = AiProviderStore(
      store: prefs,
      secrets: secrets,
      mutex: PrefsMutex(),
      prefix: 'ember_',
    );
  });

  AiProviderSettings deepseek() => AiProviderSettings(
    templateId: 'deepseek',
    address: AiTemplates.deepSeek.address,
    addedAt: DateTime.utc(2026, 11, 20),
  );

  const raw = 'sk-test0000aaaa1111bbbb';

  test('nothing saved: no provider, nothing to send with', () async {
    expect(await store.read(), isNull);
    expect(await store.provider(), isNull);
  });

  test('saved with its key, read back for its own host', () async {
    await store.save(deepseek(), key: AiSecret(raw));
    final s = (await store.read())!;
    expect(s.templateId, 'deepseek');
    expect((await store.readKey(s))!.secret.reveal(), raw);
    expect((await store.provider())!.endpoint.host, 'api.deepseek.com');
    expect(await prefs.keys(), {'ember_ai_provider'});
    expect(
      '${await prefs.get('ember_ai_provider')}',
      isNot(contains(raw)),
      reason: 'the key never goes into the preferences',
    );
  });

  test('a cloud provider without its key is not ready to send', () async {
    await store.save(deepseek());
    expect(await store.provider(), isNull);
  });

  test('a local one needs none', () async {
    await store.save(
      AiProviderSettings(
        templateId: 'ollama',
        address: 'http://192.168.2.87:11434',
        addedAt: DateTime.utc(2026, 11, 20),
      ),
    );
    expect((await store.provider())!.endpoint.local, isTrue);
  });

  test('another host drops the key: it never follows the address', () async {
    await store.save(deepseek(), key: AiSecret(raw));
    await store.save(
      AiProviderSettings(
        templateId: 'other',
        address: 'https://api.elsewhere.example/v1',
        addedAt: DateTime.utc(2026, 11, 20),
      ),
    );
    expect(await secrets.read(SecretKeys.aiProviderKey), isNull);
    // Another address may need no key; it goes without the old one.
    expect((await store.provider())!.key, isNull);
  });

  test('the same host keeps its key when settings change', () async {
    await store.save(deepseek(), key: AiSecret(raw));
    await store.save(
      deepseek().copyWith(models: const {AiTask.summary: 'deepseek-flash'}),
    );
    expect(await store.provider(), isNotNull);
  });

  test('removing forgets settings and key', () async {
    await store.save(deepseek(), key: AiSecret(raw));
    await store.remove();
    expect(await store.read(), isNull);
    expect(await secrets.read(SecretKeys.aiProviderKey), isNull);
  });

  test('**the guard**: the cap is read from the month at every send; a '
      'provider at home has none', () async {
    final dir = Directory.systemTemp.createTempSync('ai_cap');
    addTearDown(() => dir.deleteSync(recursive: true));
    final ledger = AiLedger(File('${dir.path}/ledger.json'));
    store = AiProviderStore(
      store: prefs,
      secrets: secrets,
      mutex: PrefsMutex(),
      prefix: 'ember_',
      ledger: ledger,
    );
    await store.save(deepseek(), key: AiSecret(raw));
    expect((await store.rules()).capReached, isFalse, reason: 'no cap');
    await store.setBudget(1000);
    await ledger.record(
      task: 'summary',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
      usage: const AiUsage(input: 700, output: 200),
    );
    expect((await store.rules()).capReached, isFalse, reason: '900 of 1000');
    await ledger.record(
      task: 'tags',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
      usage: const AiUsage(input: 80, output: 20),
    );
    expect((await store.rules()).capReached, isTrue);
    await store.setBudget(5000);
    expect((await store.rules()).capReached, isFalse, reason: 'raised');
    await store.setBudget(1000);
    await store.save(
      AiProviderSettings(
        templateId: 'ollama',
        address: 'http://192.168.2.87:11434',
        addedAt: DateTime.utc(2026, 11, 20),
      ),
    );
    expect((await store.rules()).capReached, isFalse, reason: 'at home');
  });

  test('cap and prices', () async {
    expect((await store.budget()).tokens, isNull);
    await store.setBudget(2000000);
    expect((await store.budget()).tokens, 2000000);
    await store.setBudget(0);
    expect((await store.budget()).tokens, isNull);
    await store.setPrices({
      'deepseek-flash': const AiPrice(
        input: 0.1,
        output: 0.4,
        cachedInput: 0.01,
      ),
    });
    final p = (await store.prices())['deepseek-flash']!;
    expect(p.output, 0.4);
    expect(p.cachedInput, 0.01);
  });

  group('the privacy settings', () {
    test('"stop all AI" holds the provider it made, at once', () async {
      await store.save(deepseek(), key: AiSecret(raw));
      final p = (await store.provider())!;
      expect((await p.rules!()).off, isFalse);
      await store.setOff(true);
      expect((await p.rules!()).off, isTrue);
      await store.setOff(false);
      expect(await prefs.get('ember_ai_off'), isNull);
    });

    test('the private list goes under the key sync reads, stamped', () async {
      await store.setPrivate(
        const PrivateList(folders: {'Talks'}),
        at: DateTime.fromMillisecondsSinceEpoch(10),
      );
      await store.setPrivate(
        const PrivateList(tags: {'Work'}),
        at: DateTime.fromMillisecondsSinceEpoch(20),
      );
      expect((await store.private()).tags, {'Work'});
      expect((await store.private()).folders, isEmpty);
      final entries = PrivateList.decode(
        await prefs.getString(PrivateList.prefsKey),
      );
      expect(entries['folder:Talks']!.removed, isTrue);
      expect(entries['folder:Talks']!.at, 20);
    });

    test(
      'the daily cap: 50 until changed, none for a provider at home',
      () async {
        expect(await store.autoPerDay(), isNull, reason: 'no provider yet');
        await store.save(deepseek(), key: AiSecret(raw));
        expect(await store.autoPerDay(), AiProviderStore.defaultAutoPerDay);
        await store.setAutoPerDay(20);
        expect(await store.autoPerDay(), 20);
        await store.save(
          AiProviderSettings(
            templateId: 'ollama',
            address: AiTemplates.ollama.address,
            addedAt: DateTime.utc(2026, 11, 20),
          ),
        );
        expect(await store.autoPerDay(), isNull);
      },
    );
  });
}
