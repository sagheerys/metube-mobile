import '../storage/key_value_store.dart';
import '../storage/private_list.dart';
import '../sync/sync_snapshot.dart';

/// **What a backup may carry of the AI settings.** A plain backup can come
/// from someone else, and the AI settings decide where a clip's titles and
/// transcripts are sent. A file that named its own provider address, turned
/// "stop all AI" off, emptied the private list or switched on the automatic
/// work would send the library to a stranger's server with no click at all.
///
/// So the provider, its limits and every switch that starts work on its own
/// stay on the device that set them, and a restore can only make the AI
/// more careful: it may turn "stop all AI" on, never off, and may add to
/// the private list, never take from it. The key itself was never in a
/// backup.
abstract final class BackupAiGuard {
  /// The provider and its limits (`ai_` / `ember_ai_`), and the switches
  /// that send on their own: translation, hearing, automatic tags and the
  /// assistant link's scope.
  static final _deviceOnly = RegExp(
    r'^(ember_)?ai_|^(ember|super)_(translate_on|hear_|auto_tags_|link_)',
  );

  static bool _isOff(String key) => key == 'ai_off' || key == 'ember_ai_off';

  /// Whether [key] never leaves, nor enters, this device through a backup.
  static bool deviceOnly(String key) =>
      key != PrivateList.prefsKey && !_isOff(key) && _deviceOnly.hasMatch(key);

  /// The cell to restore for [key] in place of [cell], or null to leave the
  /// device's own value as it is.
  static Future<Object?> admit(
    String key,
    Object? cell,
    KeyValueStore store, {
    DateTime? now,
  }) async {
    if (deviceOnly(key)) return null;
    if (_isOff(key)) {
      final on = cell is Map && cell['t'] == 'b' && cell['v'] == true;
      return on ? cell : null;
    }
    if (key != PrivateList.prefsKey) return cell;
    final incoming = switch (cell) {
      {'t': 's', 'v': final String v} => PrivateList.decode(v),
      _ => const <String, Stamped<bool>>{},
    };
    final mine = PrivateList.decode(await store.getString(key));
    final at = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final added = {
      for (final MapEntry(:key, :value) in incoming.entries)
        if (!value.removed && (mine[key]?.removed ?? true))
          key: Stamped(true, at),
    };
    if (added.isEmpty) return null;
    return {
      't': 's',
      'v': PrivateList.encode({...mine, ...added}),
    };
  }
}
