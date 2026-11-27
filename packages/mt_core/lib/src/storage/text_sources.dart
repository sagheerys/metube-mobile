import 'dart:convert';

import '../sync/stamped_json.dart';
import '../sync/sync_snapshot.dart';
import 'key_value_store.dart';

/// **Which source of a clip's text the user chose to read**, for each clip
/// and language: the platform's text, a model's transcription, or a
/// translation. Kept under [prefsKey] in the sync file's stamped shape, so
/// a device syncs it as it reads it and the choice made on the computer is
/// the one the phone opens with.
///
/// Nothing here means the default: the platform's text, unless the device
/// prefers what a model wrote ([preferAiKey]).
class TextSources {
  TextSources({required this.store, required this.mutex});

  static const prefsKey = 'text_sources';

  /// "Prefer AI text when there is one": this device's own switch, off.
  static const preferAiKey = 'prefer_ai_text';

  final KeyValueStore store;
  final PrefsMutex mutex;

  /// The key of [canonicalUrl]'s text in [language]: the language first,
  /// since a language code holds no space and a URL may hold anything.
  static String keyOf(String canonicalUrl, String language) =>
      '$language $canonicalUrl';

  Future<Map<String, Stamped<String>>> read() async =>
      decode(await store.getString(prefsKey));

  static Map<String, Stamped<String>> decode(String? text) =>
      StampedJson.readFlat(
        StampedJson.decode(text),
        (v) => v is String && v.isNotEmpty ? v : null,
      );

  /// The source chosen for each clip and language, by [keyOf]; a choice
  /// taken back is left out.
  Future<Map<String, String>> chosen() async => chosenIn(await read());

  /// The same, from a sync file's [all].
  static Map<String, String> chosenIn(Map<String, Stamped<String>> all) => {
    for (final MapEntry(:key, :value) in all.entries)
      if (value.value case final source? when !value.removed) key: source,
  };

  Future<bool> preferAi() async => await store.getBool(preferAiKey) ?? false;

  Future<void> setPreferAi(bool on) => store.setBool(preferAiKey, on);

  /// [source] chosen now for [canonicalUrl] in [language].
  Future<void> choose(
    String canonicalUrl,
    String language,
    String source, {
    DateTime? at,
  }) => _change(
    keyOf(canonicalUrl, language),
    Stamped(source, (at ?? DateTime.now()).millisecondsSinceEpoch),
  );

  /// Back to the default for [canonicalUrl] in [language], on every device.
  Future<void> clear(String canonicalUrl, String language, {DateTime? at}) =>
      _change(
        keyOf(canonicalUrl, language),
        Stamped<String>.removed((at ?? DateTime.now()).millisecondsSinceEpoch),
      );

  Future<void> _change(String key, Stamped<String> stamp) =>
      mutex.run(() async {
        final all = {...await read(), key: stamp};
        await store.setString(
          prefsKey,
          jsonEncode(StampedJson.flat(all, (v) => v)),
        );
      });
}
