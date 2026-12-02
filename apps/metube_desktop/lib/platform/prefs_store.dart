import 'dart:io';

import 'package:mt_core/mt_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'prefs_guard.dart';

/// A [KeyValueStore] over SharedPreferences, which on Windows is one JSON
/// file in `%APPDATA%\MeTube Ember\`. The same adapter as the phone apps',
/// so every shared index reads and writes here unchanged.
class SharedPrefsKeyValueStore implements KeyValueStore {
  SharedPrefsKeyValueStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<Object?> get(String key) async => _prefs.get(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  @override
  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);

  @override
  Future<void> setDouble(String key, double value) =>
      _prefs.setDouble(key, value);

  @override
  Future<void> setStringList(String key, List<String> value) =>
      _prefs.setStringList(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);

  @override
  Future<Set<String>> keys() async => _prefs.getKeys();
}

/// SharedPreferences, opened only after [PrefsGuard] has looked at its file
/// in [roaming]: the plugin throws on a file cut short, and that throw came
/// at every start, so Ember never opened until the file was deleted by hand.
Future<SharedPreferences> guardedPreferences(
  Directory roaming,
  MTLogger logger,
) async {
  await PrefsGuard(folder: roaming.path, logger: logger).guard();
  return SharedPreferences.getInstance();
}
