part of 'backup_merge.dart';

/// Tags and favourites, per (clip, tag) pair by its stamp: see
/// [BackupMerge].
Future<int> _mergeTags(KeyValueStore store, Map<String, Object> theirs) async {
  Map<String, Set<String>> tagsOf(Object? raw) {
    final decoded = raw is String && raw.isNotEmpty ? json.decode(raw) : {};
    return {
      if (decoded is Map)
        for (final MapEntry(:key, :value) in decoded.entries)
          if (value is List) key.toString(): {for (final t in value) '$t'},
    };
  }

  Map<String, Map<String, int>> stampsOf(Object? raw) {
    final decoded = raw is String && raw.isNotEmpty ? json.decode(raw) : {};
    return {
      if (decoded is Map)
        for (final MapEntry(:key, :value) in decoded.entries)
          if (value is Map)
            key.toString(): {
              for (final MapEntry(key: tag, value: ms) in value.entries)
                if (ms is int) '$tag': ms,
            },
    };
  }

  final mine = tagsOf(await store.getString('tags_index'));
  final myStamps = stampsOf(await store.getString(TagsIndex.stampsKey));
  final other = tagsOf(theirs['tags_index']);
  final otherStamps = stampsOf(theirs[TagsIndex.stampsKey]);

  final merged = <String, Set<String>>{};
  final stamps = <String, Map<String, int>>{};
  var changed = 0;
  for (final url in {
    ...mine.keys,
    ...other.keys,
    ...myStamps.keys,
    ...otherStamps.keys,
  }) {
    final tags = <String>{};
    for (final tag in {
      ...?mine[url],
      ...?other[url],
      ...?myStamps[url]?.keys,
      ...?otherStamps[url]?.keys,
    }) {
      final mineHas = mine[url]?.contains(tag) ?? false;
      final otherHas = other[url]?.contains(tag) ?? false;
      final mineAt = myStamps[url]?[tag];
      final otherAt = otherStamps[url]?[tag];
      final bool has;
      if (mineHas == otherHas) {
        has = mineHas;
      } else if (mineAt == null && otherAt == null) {
        has = true;
      } else {
        // The later change wins; an unknown date is the oldest.
        has = (otherAt ?? -1) > (mineAt ?? -1) ? otherHas : mineHas;
      }
      if (has) tags.add(tag);
      final at = [
        ?mineAt,
        ?otherAt,
      ].fold<int?>(null, (a, b) => a == null || b > a ? b : a);
      if (at != null) (stamps[url] ??= {})[tag] = at;
    }
    if (tags.isNotEmpty) merged[url] = tags;
    if (!BackupMerge._sameSet(tags, mine[url] ?? const {})) changed++;
  }
  if (changed > 0) {
    await store.setString(
      'tags_index',
      json.encode({
        for (final MapEntry(:key, :value) in merged.entries)
          key: value.toList(),
      }),
    );
  }
  await store.setString(TagsIndex.stampsKey, json.encode(stamps));
  return changed;
}

/// Each key's stamped facts merged as the sync folder merges them, the
/// later change winning, a removal included.
Future<int> _mergeAutoTags(
  KeyValueStore store,
  Map<String, Object> theirs,
) async {
  Object? same(Object? v) => v;
  final urls = <String>{};
  for (final key in AutoTagKeys.all) {
    final other = StampedJson.decode('${theirs[key] ?? ''}');
    if (other == null) continue;
    final mine = StampedJson.decode(await store.getString(key));
    final String merged;
    if (key == AutoTagKeys.vocab) {
      final a = StampedJson.readFlat(mine, same);
      final b = StampedJson.readFlat(other, same);
      merged = json.encode(StampedJson.flat(_flatMerge(a, b), same));
    } else {
      final a = StampedJson.readNested(mine, same);
      final b = StampedJson.readNested(other, same);
      final out = {
        for (final url in {...a.keys, ...b.keys})
          url: _flatMerge(a[url] ?? const {}, b[url] ?? const {}),
      };
      for (final MapEntry(key: url, value: pairs) in out.entries) {
        if (json.encode(StampedJson.flat(pairs, same)) !=
            json.encode(StampedJson.flat(a[url] ?? const {}, same))) {
          urls.add(url);
        }
      }
      merged = json.encode(StampedJson.nested(out, same));
    }
    if (merged != await store.getString(key)) {
      await store.setString(key, merged);
    }
  }
  return urls.length;
}

Map<String, Stamped<Object?>> _flatMerge(
  Map<String, Stamped<Object?>> a,
  Map<String, Stamped<Object?>> b,
) => {
  for (final key in {...a.keys, ...b.keys})
    key: switch ((a[key], b[key])) {
      (final x?, final y?) => SyncMerge.pick(x, y),
      (final x?, null) => x,
      (null, final y?) => y,
      (null, null) => throw StateError('unreachable'),
    },
};
