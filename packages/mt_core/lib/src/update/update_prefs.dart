import 'dart:convert';

import '../storage/key_value_store.dart';

/// Self-update preferences.
///
/// **A store of its own rather than fields in `SuperSettings` or
/// `LiteSettings`**: the feature arrives behind a new path, so it touches
/// neither settings loading nor settings saving (rule 5).
class UpdatePrefs {
  UpdatePrefs({required this.store, required this.mutex});

  final KeyValueStore store;
  final PrefsMutex mutex;

  static const String autoCheckKey = 'update_auto_check';
  static const String lastCheckKey = 'update_last_check';
  static const String skippedVersionKey = 'update_skipped_version';

  /// The version of the downloaded file sitting in the cache. Wiped once
  /// the app is that version.
  static const String downloadedVersionKey = 'update_downloaded_version';

  /// The newest version whose "what's new" was shown, or recorded silently
  /// on a fresh install.
  static const String lastSeenVersionKey = 'update_last_seen_version';

  /// The notes of the newest release the check found, kept so "what's new"
  /// can show them after the update without a network.
  static const String notesKey = 'update_notes';

  /// The version the last system notification told of. A version is told
  /// of once, however many checks find it afterwards.
  static const String notifiedVersionKey = 'update_notified_version';

  /// **On by default**: whoever never opens settings is exactly who needs
  /// updates most.
  Future<bool> autoCheck() async => await store.getBool(autoCheckKey) ?? true;

  Future<void> setAutoCheck(bool value) =>
      mutex.run(() => store.setBool(autoCheckKey, value));

  Future<DateTime?> lastCheck() async {
    final ms = await store.getInt(lastCheckKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Stamped **after every attempt**, successful or not: a private
  /// repository or a dead network must not repeat the request at every
  /// launch.
  Future<void> markChecked(DateTime when) =>
      mutex.run(() => store.setInt(lastCheckKey, when.millisecondsSinceEpoch));

  Future<String?> skippedVersion() => store.getString(skippedVersionKey);

  Future<void> skipVersion(String version) =>
      mutex.run(() => store.setString(skippedVersionKey, version));

  /// Called after a successful install, or an old skip would keep muting a
  /// later release if version numbers ever moved backwards.
  Future<void> clearSkip() => mutex.run(() => store.remove(skippedVersionKey));

  Future<String?> downloadedVersion() => store.getString(downloadedVersionKey);

  Future<void> setDownloadedVersion(String version) =>
      mutex.run(() => store.setString(downloadedVersionKey, version));

  Future<void> clearDownloaded() =>
      mutex.run(() => store.remove(downloadedVersionKey));

  Future<String?> lastSeenVersion() => store.getString(lastSeenVersionKey);

  Future<void> setLastSeenVersion(String version) =>
      mutex.run(() => store.setString(lastSeenVersionKey, version));

  Future<String?> notifiedVersion() => store.getString(notifiedVersionKey);

  /// True the first time it is asked about [version] and false ever after.
  /// Read and written under one lock: the check at launch and the one on
  /// return can finish together, and both would otherwise post.
  Future<bool> claimNotice(String version) => mutex.run(() async {
    if (await store.getString(notifiedVersionKey) == version) return false;
    await store.setString(notifiedVersionKey, version);
    return true;
  });

  /// The saved notes as (version, notes), or `null`.
  Future<(String, String)?> savedNotes() async {
    final raw = await store.getString(notesKey);
    if (raw == null) return null;
    try {
      final decoded = json.decode(raw);
      if (decoded is! Map) return null;
      final version = decoded['version'];
      final notes = decoded['notes'];
      if (version is! String || notes is! String) return null;
      return (version, notes);
    } on FormatException {
      return null; // a broken entry only costs the offline copy
    }
  }

  Future<void> saveNotes(String version, String notes) => mutex.run(
    () => store.setString(
      notesKey,
      json.encode({'version': version, 'notes': notes}),
    ),
  );
}
