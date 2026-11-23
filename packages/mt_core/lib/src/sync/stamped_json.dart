import 'dart:convert';

import 'sync_snapshot.dart';

/// **Stamped facts as JSON**, the way the sync file writes them and the
/// stores that keep their facts in the same shape save them:
/// `{"at": ms, "v": value}` for a value, `{"at": ms, "removed": true}` for
/// a removal.
///
/// Read tolerantly: an entry that cannot be read is dropped alone, so one
/// bad line from another device never costs the rest.
abstract final class StampedJson {
  /// [value] as a whole number, also when JSON wrote it as `3.0`.
  static int? integer(Object? value) => switch (value) {
    final int i => i,
    final double d when d == d.roundToDouble() => d.toInt(),
    _ => null,
  };

  /// A stored JSON text decoded, or null when it is missing or broken.
  static Object? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  /// [value] when it is a JSON object, with its keys as strings.
  static Map<String, Object?>? object(Object? value) => value is Map
      ? {for (final MapEntry(:key, :value) in value.entries) '$key': value}
      : null;

  static Map<String, Object?> entry<T>(
    Stamped<T> s,
    Object? Function(T) write,
  ) => s.removed
      ? {'at': s.at, 'removed': true}
      : {'at': s.at, 'v': write(s.value as T)};

  static Map<String, Object?> flat<T>(
    Map<String, Stamped<T>> map,
    Object? Function(T) write,
  ) => {
    for (final MapEntry(:key, :value) in map.entries) key: entry(value, write),
  };

  static Map<String, Object?> nested<T>(
    Map<String, Map<String, Stamped<T>>> map,
    Object? Function(T) write,
  ) => {
    for (final MapEntry(:key, :value) in map.entries) key: flat(value, write),
  };

  /// One stamped entry, or null when it cannot be read: a removal needs
  /// only its time; a value needs a time and a value this version
  /// understands.
  static Stamped<T>? readEntry<T>(Object? raw, T? Function(Object?) read) {
    if (raw is! Map) return null;
    final at = integer(raw['at']);
    if (at == null || at < 0) return null;
    if (raw['removed'] == true) return Stamped<T>.removed(at);
    final value = read(raw['v']);
    return value == null ? null : Stamped<T>(value, at);
  }

  static Map<String, Stamped<T>> readFlat<T>(
    Object? raw,
    T? Function(Object?) read,
  ) => {
    if (raw is Map)
      for (final MapEntry(:key, :value) in raw.entries)
        '$key': ?readEntry(value, read),
  };

  static Map<String, Map<String, Stamped<T>>> readNested<T>(
    Object? raw,
    T? Function(Object?) read,
  ) => {
    if (raw is Map)
      for (final MapEntry(:key, :value) in raw.entries)
        if (readFlat(value, read) case final inner when inner.isNotEmpty)
          '$key': inner,
  };
}
