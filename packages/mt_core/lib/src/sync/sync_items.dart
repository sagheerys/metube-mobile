import 'stamped_json.dart';

/// A saved list's own fields, apart from who is in it.
class SyncList {
  const SyncList({
    required this.name,
    this.pinned = false,
    this.createdAt = 0,
    this.order = const [],
  });

  final String name;
  final bool pinned;
  final int createdAt;

  /// The members' keys in the list's order; members missing from it go
  /// after, by when they joined.
  final List<String> order;

  Map<String, Object?> toJson() => {
    'name': name,
    'pinned': pinned,
    'createdAt': createdAt,
    'order': order,
  };

  static SyncList? fromJson(Object? json) => json is Map
      ? SyncList(
          name: '${json['name'] ?? ''}',
          pinned: json['pinned'] == true,
          createdAt: StampedJson.integer(json['createdAt']) ?? 0,
          order: [
            if (json['order'] case final List order)
              for (final key in order) '$key',
          ],
        )
      : null;
}

/// What a list keeps about one member besides its key, so a device that
/// has never seen the clip can still show it.
class SyncMember {
  const SyncMember({this.title, this.thumbnail, this.serverFilename});

  final String? title;
  final String? thumbnail;
  final String? serverFilename;

  Map<String, Object?> toJson() => {
    'title': ?title,
    'thumbnail': ?thumbnail,
    'serverFilename': ?serverFilename,
  };

  static SyncMember fromJson(Object? json) => json is Map
      ? SyncMember(
          title: json['title']?.toString(),
          thumbnail: json['thumbnail']?.toString(),
          serverFilename: json['serverFilename']?.toString(),
        )
      : const SyncMember();
}

/// A saved search: its name and the query it runs.
class SyncSearch {
  const SyncSearch({required this.name, required this.query});

  final String name;
  final String query;

  Map<String, Object?> toJson() => {'name': name, 'query': query};

  static SyncSearch? fromJson(Object? json) => json is Map
      ? SyncSearch(
          name: '${json['name'] ?? ''}',
          query: '${json['query'] ?? ''}',
        )
      : null;
}
