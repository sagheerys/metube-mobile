import 'dart:convert';

import '../sync/stamped_json.dart';
import '../sync/sync_snapshot.dart';
import 'key_value_store.dart';

/// **The transcripts the user deleted**, by their file name, kept under
/// [prefsKey] in the sync file's stamped shape so a device syncs it as it
/// reads it.
///
/// Transcripts are joined across devices: each keeps what the others hold
/// and it lacks. Without this, one deleted on the phone came back from the
/// computer's folder at the next sync. A name here is "gone since": no
/// device keeps or hands back a copy fetched before then, and automatic
/// fetching leaves it alone. A fetch the user asks for after it clears it,
/// as a removal stamped later, and that copy travels again.
class TranscriptsGone {
  TranscriptsGone({required this.store, required this.mutex});

  static const prefsKey = 'transcripts_gone';

  final KeyValueStore store;
  final PrefsMutex mutex;

  Future<Map<String, Stamped<bool>>> read() async =>
      decode(await store.getString(prefsKey));

  static Map<String, Stamped<bool>> decode(String? text) =>
      StampedJson.readFlat(
        StampedJson.decode(text),
        (v) => v == true ? true : null,
      );

  /// Since when each name is gone, in epoch milliseconds; names a later
  /// fetch cleared are left out.
  Future<Map<String, int>> since() async => sinceIn(await read());

  /// The same, from a sync file's [all].
  static Map<String, int> sinceIn(Map<String, Stamped<bool>> all) => {
    for (final MapEntry(:key, :value) in all.entries)
      if (!value.removed) key: value.at,
  };

  /// Whether a copy of [name] fetched at [fetchedAt] was deleted after.
  static bool isGone(Map<String, int> since, String name, DateTime fetchedAt) =>
      switch (since[name]) {
        final at? => fetchedAt.millisecondsSinceEpoch <= at,
        null => false,
      };

  /// [names] deleted now.
  Future<void> mark(Iterable<String> names, {DateTime? at}) => _change(
    names,
    Stamped(true, (at ?? DateTime.now()).millisecondsSinceEpoch),
  );

  /// [name] fetched again on the user's word: it beats the deletion.
  Future<void> clear(String name, {DateTime? at}) async {
    if (!(await read()).containsKey(name)) return;
    await _change([
      name,
    ], Stamped<bool>.removed((at ?? DateTime.now()).millisecondsSinceEpoch));
  }

  Future<void> _change(Iterable<String> names, Stamped<bool> stamp) =>
      mutex.run(() async {
        final all = {...await read(), for (final n in names) n: stamp};
        await store.setString(
          prefsKey,
          jsonEncode(StampedJson.flat(all, (v) => v)),
        );
      });
}
