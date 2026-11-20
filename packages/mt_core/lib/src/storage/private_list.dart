import 'dart:convert';

import '../sync/sync_snapshot.dart';

/// **The folders and tags the user keeps away from services outside the
/// home**: nothing in them goes to a model on the internet, and a linked
/// assistant never sees them. A program on the home network still works
/// on them.
///
/// Kept as stamped entries, so it syncs like tags do: adding a folder on
/// one device and removing a tag on another both survive the merge.
class PrivateList {
  const PrivateList({this.folders = const {}, this.tags = const {}});

  /// Where both apps keep the stamped entries.
  static const prefsKey = 'ai_private';

  static const empty = PrivateList();

  /// Top-level folders on the server, as the library names them.
  final Set<String> folders;
  final Set<String> tags;

  bool get isEmpty => folders.isEmpty && tags.isEmpty;

  /// Whether a clip in [folder] with [tags] is kept away. Checked at every
  /// send, not when work is queued: the list may change in between.
  bool covers({String? folder, Iterable<String> tags = const []}) =>
      (folder != null && folders.contains(folder)) ||
      tags.any(this.tags.contains);

  static String folderKey(String name) => 'folder:$name';
  static String tagKey(String name) => 'tag:$name';

  /// The list the stamped [entries] describe.
  static PrivateList of(Map<String, Stamped<bool>> entries) {
    final folders = <String>{}, tags = <String>{};
    for (final MapEntry(:key, :value) in entries.entries) {
      if (value.removed) continue;
      if (key.startsWith('folder:')) folders.add(key.substring(7));
      if (key.startsWith('tag:')) tags.add(key.substring(4));
    }
    return PrivateList(folders: folders, tags: tags);
  }

  /// [entries] changed to hold exactly [next]: what was added is stamped
  /// [now], what was taken out becomes a removal stamped [now], and the
  /// rest keeps its time.
  static Map<String, Stamped<bool>> change(
    Map<String, Stamped<bool>> entries,
    PrivateList next,
    int now,
  ) {
    final wanted = {
      for (final f in next.folders) folderKey(f),
      for (final t in next.tags) tagKey(t),
    };
    return {
      for (final MapEntry(:key, :value) in entries.entries)
        key: wanted.contains(key)
            ? (value.removed ? Stamped(true, now) : value)
            : (value.removed ? value : Stamped<bool>.removed(now)),
      for (final key in wanted)
        if (!entries.containsKey(key)) key: Stamped(true, now),
    };
  }

  static Map<String, Stamped<bool>> decode(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const {};
      return {
        for (final MapEntry(:key, :value) in json.entries)
          if (value case {'at': final int at} when at >= 0)
            '$key': value['removed'] == true
                ? Stamped<bool>.removed(at)
                : Stamped(true, at),
      };
    } on FormatException {
      return const {};
    }
  }

  static String encode(Map<String, Stamped<bool>> entries) => jsonEncode({
    for (final MapEntry(:key, :value) in entries.entries)
      key: {'at': value.at, if (value.removed) 'removed': true},
  });
}
