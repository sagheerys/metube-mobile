import 'dart:convert';

import 'stamped_json.dart';
import 'sync_items.dart';

export 'sync_items.dart';

/// One synced fact and when it last changed: a value that is there, or a
/// removal ([removed]) that must beat any older value from another device.
///
/// [at] is in epoch milliseconds; 0 means "written before stamping", the
/// oldest possible time.
class Stamped<T> {
  const Stamped(this.value, this.at) : removed = false;

  const Stamped.removed(this.at) : value = null, removed = true;

  final T? value;
  final int at;
  final bool removed;

  @override
  bool operator ==(Object other) =>
      other is Stamped<T> &&
      other.at == at &&
      other.removed == removed &&
      jsonEncode(other.value) == jsonEncode(value);

  @override
  int get hashCode => Object.hash(at, removed, jsonEncode(value));

  @override
  String toString() => removed ? 'removed@$at' : '$value@$at';
}

/// **One device's file in the sync folder** (`<device>/library.json`):
/// everything it shares, each fact with its own time.
///
/// Tags and list members are kept **per pair**, (clip, tag) and (list,
/// clip), so a tag added on each of two devices survives a merge instead of
/// the newer clip overwriting the older whole. The favourite is the
/// favourites tag, so it travels as one more pair.
///
/// Read tolerantly: an unknown field is skipped, one bad entry is dropped
/// alone, and a file of a newer format is read for what this version
/// understands.
class SyncSnapshot {
  const SyncSnapshot({
    required this.deviceId,
    required this.deviceKind,
    this.appVersion = '',
    this.writtenAt = 0,
    this.tags = const {},
    this.positions = const {},
    this.lists = const {},
    this.members = const {},
    this.searches = const {},
    this.private = const {},
    this.aiErasedAt = 0,
    this.autoTags = const {},
    this.autoTagRejections = const {},
    this.autoTagVocab = const {},
    this.transcriptsGone = const {},
    this.textSources = const {},
  });

  /// The format this version writes. A file with a higher number is still
  /// read, for the fields named here.
  static const format = 1;

  final String deviceId;

  /// `phone` or `ember`, readable in the folder's name.
  final String deviceKind;
  final String appVersion;
  final int writtenAt;

  /// By clip, then tag.
  final Map<String, Map<String, Stamped<bool>>> tags;

  /// By clip: the position in milliseconds, removed when finished.
  final Map<String, Stamped<int>> positions;

  /// By list id.
  final Map<String, Stamped<SyncList>> lists;

  /// By list id, then member key (the clip's canonical URL).
  final Map<String, Map<String, Stamped<SyncMember>>> members;

  /// By saved search id.
  final Map<String, Stamped<SyncSearch>> searches;

  /// The folders and tags kept away from services outside the home, by
  /// [PrivateList] key. One list for every device, so what is set aside on
  /// the computer is set aside on the phone too.
  final Map<String, Stamped<bool>> private;

  /// When "erase everything AI made" last ran on any device, in epoch
  /// milliseconds; 0 when never. Every device erases what was made before
  /// it, and no device copies such a thing back from another.
  final int aiErasedAt;

  /// The tags the AI put on clips, by clip then tag id, each with how sure
  /// it was and what it read (`{"c": 0.82, "from": "title"}`). A field of
  /// its own, so the user's tags above never mix with them.
  final Map<String, Map<String, Stamped<Map<String, Object?>>>> autoTags;

  /// The AI's tags the user took off a clip, by clip then tag id: such a
  /// tag never comes back on that clip, from any device.
  final Map<String, Map<String, Stamped<bool>>> autoTagRejections;

  /// The AI's list of tags, by tag id (`{"name": ..., "aliases": [...]}`),
  /// so every device tags from the same list.
  final Map<String, Stamped<Map<String, Object?>>> autoTagVocab;

  /// The transcripts the user deleted, by their file name: a value is
  /// "gone since", and no device keeps or hands back a copy older than it;
  /// a removal is a fetch the user asked for after, which beats it.
  final Map<String, Stamped<bool>> transcriptsGone;

  /// The source of a clip's text the user chose to read, by
  /// [TextSources.keyOf]; a removal is a choice taken back.
  final Map<String, Stamped<String>> textSources;

  SyncSnapshot copyWith({
    String? deviceId,
    String? deviceKind,
    String? appVersion,
    int? writtenAt,
    Map<String, Map<String, Stamped<bool>>>? tags,
    Map<String, Stamped<int>>? positions,
    Map<String, Stamped<SyncList>>? lists,
    Map<String, Map<String, Stamped<SyncMember>>>? members,
    Map<String, Stamped<SyncSearch>>? searches,
    Map<String, Stamped<bool>>? private,
    int? aiErasedAt,
    Map<String, Map<String, Stamped<Map<String, Object?>>>>? autoTags,
    Map<String, Map<String, Stamped<bool>>>? autoTagRejections,
    Map<String, Stamped<Map<String, Object?>>>? autoTagVocab,
    Map<String, Stamped<bool>>? transcriptsGone,
    Map<String, Stamped<String>>? textSources,
  }) => SyncSnapshot(
    deviceId: deviceId ?? this.deviceId,
    deviceKind: deviceKind ?? this.deviceKind,
    appVersion: appVersion ?? this.appVersion,
    writtenAt: writtenAt ?? this.writtenAt,
    tags: tags ?? this.tags,
    positions: positions ?? this.positions,
    lists: lists ?? this.lists,
    members: members ?? this.members,
    searches: searches ?? this.searches,
    private: private ?? this.private,
    aiErasedAt: aiErasedAt ?? this.aiErasedAt,
    autoTags: autoTags ?? this.autoTags,
    autoTagRejections: autoTagRejections ?? this.autoTagRejections,
    autoTagVocab: autoTagVocab ?? this.autoTagVocab,
    transcriptsGone: transcriptsGone ?? this.transcriptsGone,
    textSources: textSources ?? this.textSources,
  );

  String encode() => const JsonEncoder.withIndent(' ').convert({
    'format': format,
    'device': {'id': deviceId, 'kind': deviceKind, 'app': appVersion},
    'writtenAt': writtenAt,
    'tags': StampedJson.nested(tags, (v) => v),
    'positions': StampedJson.flat(positions, (v) => v),
    'lists': StampedJson.flat(lists, (v) => v.toJson()),
    'members': StampedJson.nested(members, (v) => v.toJson()),
    'searches': StampedJson.flat(searches, (v) => v.toJson()),
    // New and optional: an older app skips these keys.
    if (private.isNotEmpty) 'private': StampedJson.flat(private, (v) => v),
    if (aiErasedAt > 0) 'aiErasedAt': aiErasedAt,
    if (autoTags.isNotEmpty) 'autoTags': StampedJson.nested(autoTags, _same),
    if (autoTagRejections.isNotEmpty)
      'autoTagRejections': StampedJson.nested(autoTagRejections, _same),
    if (autoTagVocab.isNotEmpty)
      'autoTagVocab': StampedJson.flat(autoTagVocab, _same),
    if (transcriptsGone.isNotEmpty)
      'transcriptsGone': StampedJson.flat(transcriptsGone, (v) => v),
    if (textSources.isNotEmpty)
      'textSources': StampedJson.flat(textSources, (v) => v),
  });

  static Object? _same(Object? v) => v;

  /// Whether [id] can be a device's name: letters, digits, `-` and `_`,
  /// as [SyncFolder.newDeviceId] makes them. The name becomes a folder in
  /// the sync folder, and the file is written by another device, so
  /// anything that could climb out of it (`..`, a separator) is refused.
  static bool isDeviceId(String id) => _deviceId.hasMatch(id);

  static final _deviceId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  /// The file's contents, or null when it is not a sync file at all.
  static SyncSnapshot? decode(String contents) {
    final Object? json;
    try {
      json = jsonDecode(contents);
    } on FormatException {
      return null;
    }
    if (json is! Map || json['device'] is! Map) return null;
    final device = json['device'] as Map;
    final id = device['id'];
    if (id is! String ||
        !isDeviceId(id) ||
        StampedJson.integer(json['format']) == null) {
      return null;
    }
    return SyncSnapshot(
      deviceId: id,
      deviceKind: '${device['kind'] ?? ''}',
      appVersion: '${device['app'] ?? ''}',
      writtenAt: StampedJson.integer(json['writtenAt']) ?? 0,
      tags: StampedJson.readNested(
        json['tags'],
        (v) => v == true ? true : null,
      ),
      positions: StampedJson.readFlat(json['positions'], StampedJson.integer),
      lists: StampedJson.readFlat(json['lists'], SyncList.fromJson),
      members: StampedJson.readNested(json['members'], SyncMember.fromJson),
      searches: StampedJson.readFlat(json['searches'], SyncSearch.fromJson),
      private: StampedJson.readFlat(
        json['private'],
        (v) => v == true ? true : null,
      ),
      aiErasedAt: switch (StampedJson.integer(json['aiErasedAt'])) {
        final at? when at > 0 => at,
        _ => 0,
      },
      autoTags: StampedJson.readNested(json['autoTags'], StampedJson.object),
      autoTagRejections: StampedJson.readNested(
        json['autoTagRejections'],
        (v) => v == true ? true : null,
      ),
      autoTagVocab: StampedJson.readFlat(
        json['autoTagVocab'],
        StampedJson.object,
      ),
      transcriptsGone: StampedJson.readFlat(
        json['transcriptsGone'],
        (v) => v == true ? true : null,
      ),
      textSources: StampedJson.readFlat(
        json['textSources'],
        (v) => v is String && v.isNotEmpty ? v : null,
      ),
    );
  }
}
