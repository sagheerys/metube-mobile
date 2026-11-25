import 'dart:convert';

import 'package:mt_core/mt_core.dart';

import '../provider/ai_provider.dart';
import '../provider/ai_secret.dart';
import '../store/ai_ledger.dart';
import 'ai_provider_settings.dart';

/// Where the provider is kept: its settings in the app's preferences, its
/// key in the secret store, bound to the host it was pasted for. Super and
/// Ember each give it their own stores and key names; the rules are the
/// same.
final class AiProviderStore {
  AiProviderStore({
    required this.store,
    required this.secrets,
    required this.mutex,
    this.prefix = '',
    this.ledger,
  });

  final KeyValueStore store;
  final SecretStore secrets;
  final PrefsMutex mutex;

  /// What the month spent, read at every send against the cap. None
  /// (tests) holds no cap.
  final AiLedger? ledger;

  /// The app's own prefix for its preference keys (`ember_`).
  final String prefix;

  String get _settings => '${prefix}ai_provider';
  String get _budget => '${prefix}ai_budget_tokens';
  String get _prices => '${prefix}ai_prices';
  String get _off => offKey(prefix);

  /// Where "stop all AI" is kept, for an app that reads it before its
  /// first frame.
  static String offKey(String prefix) => '${prefix}ai_off';
  String get _autoPerDay => '${prefix}ai_auto_per_day';
  String get _notices => '${prefix}ai_notices';

  /// The daily cap on automatic work until the user changes it.
  static const defaultAutoPerDay = 50;

  Future<AiProviderSettings?> read() async {
    final raw = await store.get(_settings);
    return AiProviderSettings.decode(raw is String ? raw : null);
  }

  /// Saves [settings], and [key] with it when one is given. A provider at
  /// another host than the saved one drops the old key: a key is never sent
  /// anywhere but the host it was pasted for.
  Future<void> save(AiProviderSettings settings, {AiSecret? key}) =>
      mutex.run(() async {
        final before = AiProviderSettings.decode(switch (await store.get(
          _settings,
        )) {
          final String s => s,
          _ => null,
        });
        await store.setString(_settings, settings.encode());
        final host = settings.endpoint.host;
        if (key != null && !key.isEmpty) {
          await secrets.write(
            SecretKeys.aiProviderKey,
            encodeStoredKey(host, key),
          );
        } else if (before != null && before.endpoint.host != host) {
          await secrets.delete(SecretKeys.aiProviderKey);
        }
      });

  /// The key for the saved provider, when one was pasted for its host.
  Future<AiKey?> readKey(AiProviderSettings settings) async => decodeStoredKey(
    await secrets.read(SecretKeys.aiProviderKey),
    settings.endpoint.host,
  );

  Future<void> deleteKey() => secrets.delete(SecretKeys.aiProviderKey);

  /// Forgets the provider and its key. What it produced stays.
  Future<void> remove() => mutex.run(() async {
    await store.remove(_settings);
    await secrets.delete(SecretKeys.aiProviderKey);
  });

  /// The provider ready to send, or null when there is none or it needs a
  /// key that is missing.
  Future<AiProvider?> provider() async {
    final s = await read();
    if (s == null) return null;
    final key = await readKey(s);
    if (key == null && s.template.needsKey) return null;
    return AiProvider(s.endpoint, key: key, rules: rules);
  }

  /// The privacy settings as they are now, read again at every send.
  Future<AiSendRules> rules() async {
    final s = await read();
    return AiSendRules(
      off: await isOff(),
      private: await private(),
      localOnly: s?.localOnly ?? false,
      capReached: await capReached(s),
    );
  }

  /// Whether this month spent the cap the user set. A provider at home has
  /// none, as it costs nothing.
  Future<bool> capReached([AiProviderSettings? settings]) async {
    final s = settings ?? await read();
    final l = ledger;
    if (s == null || l == null || s.endpoint.local) return false;
    final used = AiLedger.used(await l.month(), await budget(), await prices());
    return used != null && used >= 1;
  }

  /// "Stop all AI".
  Future<bool> isOff() async => await store.getBool(_off) ?? false;

  Future<void> setOff(bool off) =>
      mutex.run(() => off ? store.setBool(_off, true) : store.remove(_off));

  /// The private folders and tags. Kept under the key sync reads, so the
  /// list is one for every device.
  Future<PrivateList> private() async => PrivateList.of(
    PrivateList.decode(await store.getString(PrivateList.prefsKey)),
  );

  Future<void> setPrivate(PrivateList next, {DateTime? at}) => mutex.run(
    () async => store.setString(
      PrivateList.prefsKey,
      PrivateList.encode(
        PrivateList.change(
          PrivateList.decode(await store.getString(PrivateList.prefsKey)),
          next,
          (at ?? DateTime.now()).millisecondsSinceEpoch,
        ),
      ),
    ),
  );

  /// How many automatic jobs may start in a day before the rest wait for
  /// a yes; null for a provider at home, which costs nothing.
  Future<int?> autoPerDay() async {
    final s = await read();
    if (s == null || s.endpoint.local) return null;
    final v = await store.get(_autoPerDay);
    return v is int && v > 0 ? v : defaultAutoPerDay;
  }

  Future<void> setAutoPerDay(int perDay) =>
      mutex.run(() => store.setInt(_autoPerDay, perDay));

  /// Whether long AI work tells the user when it ends; on until they
  /// turn it off, as the rule that decides keeps it quiet.
  Future<bool> noticesOn() async => await store.get(_notices) != false;

  Future<void> setNoticesOn(bool on) =>
      mutex.run(() => store.setBool(_notices, on));

  Future<AiBudget> budget() async {
    final v = await store.get(_budget);
    return AiBudget(tokens: v is int && v > 0 ? v : null);
  }

  Future<void> setBudget(int? tokens) => mutex.run(
    () => tokens == null || tokens <= 0
        ? store.remove(_budget)
        : store.setInt(_budget, tokens),
  );

  /// The user's prices, per million tokens, by model.
  Future<Map<String, AiPrice>> prices() async {
    final v = await store.get(_prices);
    if (v is! String) return const {};
    try {
      final raw = jsonDecode(v);
      if (raw is! Map) return const {};
      return {
        for (final e in raw.entries)
          if (e.value case {'in': final num i, 'out': final num o})
            '${e.key}': AiPrice(
              input: i.toDouble(),
              output: o.toDouble(),
              cachedInput: (e.value['cached'] as num?)?.toDouble(),
            ),
      };
    } on FormatException {
      return const {};
    }
  }

  Future<void> setPrices(Map<String, AiPrice> prices) => mutex.run(
    () => store.setString(
      _prices,
      jsonEncode({
        for (final e in prices.entries)
          e.key: {
            'in': e.value.input,
            'out': e.value.output,
            'cached': e.value.cachedInput,
          },
      }),
    ),
  );
}
