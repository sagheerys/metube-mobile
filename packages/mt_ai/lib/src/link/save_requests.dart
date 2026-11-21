import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'library_snapshot.dart';
import 'summary_draft.dart';

/// What a linked assistant may ask to save. A tag or a playlist only adds;
/// a summary may stand in for one the clip has, and only once the user
/// says so.
enum SaveKind { tag, playlist, summary }

abstract final class SaveLimits {
  /// Clips in one request: enough for a real list, few enough to review.
  static const maxClips = 50;

  /// Requests waiting together; past it the assistant is told to wait for
  /// the user rather than pile more up.
  static const maxWaiting = 20;

  /// The app's own limit on a tag's name. The companion cannot import the
  /// library that holds it, so a test in Ember checks the two agree.
  static const maxTagLength = 24;

  static const maxPlaylistName = 80;
  static const maxAssistantName = 40;

  /// Far above any request written here, a summary at its longest
  /// included; past it the file is not one.
  static const maxFileBytes = 64 * 1024;
}

/// One request: add [name] as a tag to [clips], make a playlist of them (or
/// add them to the playlist of that name), or save [summary] as the card
/// of the one clip in [clips], written in the language [name]. Written by
/// the companion, shown and applied by Ember only after the user accepts
/// it.
class SaveRequest {
  SaveRequest({
    required this.id,
    required this.kind,
    required this.name,
    required List<String> clips,
    required this.askedAt,
    this.assistant,
    this.summary,
  }) : clips = List.unmodifiable(clips);

  final String id;
  final SaveKind kind;
  final String name;
  final List<String> clips;
  final DateTime askedAt;

  /// The name the assistant gave when it connected, when it gave one.
  final String? assistant;

  /// The summary of a request of kind [SaveKind.summary]; null otherwise.
  final SummaryDraft? summary;

  static final _id = RegExp(r'^r_[0-9a-f]{16}$');
  static final _language = RegExp(r'^[a-z]{2,3}(-[A-Za-z0-9]{2,8})?$');
  static final _control = RegExp(r'[\u0000-\u001f\u007f-\u009f  ]');

  static bool isRequestId(String s) => _id.hasMatch(s);

  /// [raw] as a name of this [kind]: trimmed, spaces folded, and null when
  /// empty, too long or holding control characters.
  static String? cleanName(SaveKind kind, String raw) {
    if (kind == SaveKind.summary) {
      return _language.hasMatch(raw) ? raw : null;
    }
    final name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    final max = kind == SaveKind.tag
        ? SaveLimits.maxTagLength
        : SaveLimits.maxPlaylistName;
    if (name.isEmpty || name.runes.length > max) return null;
    return _control.hasMatch(name) ? null : name;
  }

  /// A new id: the time and a random part, so two requests in the same
  /// moment still differ.
  static String newId(DateTime now, [Random? random]) {
    final r = random ?? Random.secure();
    final time = now.microsecondsSinceEpoch & 0xFFFFFFFF;
    final noise = r.nextInt(1 << 32);
    String hex(int v) => v.toRadixString(16).padLeft(8, '0');
    return 'r_${hex(time)}${hex(noise)}';
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'name': name,
    'clips': clips,
    'at': askedAt.toUtc().toIso8601String(),
    'assistant': ?assistant,
    if (summary case final s?) 'summary': s.toJson(),
  };

  /// Null for anything this version would not have written: any program on
  /// the computer can drop a file in the folder.
  static SaveRequest? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'], at = DateTime.tryParse('${raw['at']}');
    final kind = SaveKind.values.asNameMap()[raw['kind']];
    final list = raw['clips'];
    if (id is! String || !isRequestId(id) || kind == null || at == null) {
      return null;
    }
    final name = raw['name'] is String
        ? cleanName(kind, raw['name'] as String)
        : null;
    if (name == null || list is! List) return null;
    final clips = <String>[
      ...{
        for (final c in list)
          if (c is String && SnapshotClip.isClipId(c)) c,
      },
    ];
    if (clips.isEmpty ||
        clips.length != list.length ||
        clips.length > SaveLimits.maxClips) {
      return null;
    }
    // A summary belongs to one clip, and is nothing without its text.
    final summary = kind == SaveKind.summary
        ? SummaryDraft.fromJson(raw['summary'])
        : null;
    if (kind == SaveKind.summary && (clips.length != 1 || summary == null)) {
      return null;
    }
    final who = raw['assistant'];
    return SaveRequest(
      id: id,
      kind: kind,
      name: name,
      clips: clips,
      askedAt: at,
      assistant: who is String && who.isNotEmpty ? _assistantName(who) : null,
      summary: summary,
    );
  }

  static String? _assistantName(String raw) {
    final name = raw.trim();
    if (name.isEmpty || _control.hasMatch(name)) return null;
    return name.runes.length <= SaveLimits.maxAssistantName
        ? name
        : String.fromCharCodes(name.runes.take(SaveLimits.maxAssistantName));
  }

  /// [raw] as an assistant name fit to store, or null.
  static String? assistantName(String? raw) =>
      raw == null ? null : _assistantName(raw);
}

/// The names some MCP clients give themselves, as their users know them.
const _clientNames = {
  'claude-ai': 'Claude Desktop',
  'claude-code': 'Claude Code',
};

/// [raw], the name an assistant sent when it connected, as the user knows
/// that assistant.
String shownAssistant(String raw) => _clientNames[raw.toLowerCase()] ?? raw;

/// The folder of save requests, `link/requests` in Ember's data folder. The
/// companion writes; Ember reads, applies what the user accepts, and
/// removes each request once it is decided.
class SaveRequests {
  SaveRequests(this.dataDir);

  final Directory dataDir;

  Directory get folder => Directory(
    [dataDir.path, 'link', 'requests'].join(Platform.pathSeparator),
  );

  File fileOf(String id) {
    if (!SaveRequest.isRequestId(id)) {
      throw ArgumentError.value(id, 'id', 'not a request id');
    }
    return File('${folder.path}${Platform.pathSeparator}$id.json');
  }

  /// How many request files wait, read or not.
  Future<int> waiting() async {
    try {
      if (!await folder.exists()) return 0;
      var n = 0;
      await for (final e in folder.list()) {
        if (e is File && e.path.endsWith('.json')) n++;
      }
      return n;
    } on FileSystemException {
      return 0;
    }
  }

  /// The requests that read cleanly, oldest first. A file that does not is
  /// left for [removeBad] to clear.
  Future<List<SaveRequest>> list() async {
    final found = <SaveRequest>[];
    try {
      if (!await folder.exists()) return found;
      await for (final e in folder.list()) {
        if (e is! File) continue;
        final r = await _read(e);
        if (r != null) found.add(r);
      }
    } on FileSystemException {
      return found;
    }
    found.sort((a, b) => a.askedAt.compareTo(b.askedAt));
    return found;
  }

  /// Removes every file in the folder that is not a request this version
  /// reads, so a bad file never counts against [SaveLimits.maxWaiting].
  Future<void> removeBad() async {
    try {
      if (!await folder.exists()) return;
      await for (final e in folder.list()) {
        if (e is File && !e.path.endsWith('.new') && await _read(e) == null) {
          await _delete(e);
        }
      }
    } on FileSystemException {
      return;
    }
  }

  Future<SaveRequest?> _read(File f) async {
    final name = f.uri.pathSegments.last;
    if (!name.endsWith('.json')) return null;
    try {
      if (await f.length() > SaveLimits.maxFileBytes) return null;
      final r = SaveRequest.fromJson(jsonDecode(await f.readAsString()));
      return r != null && '${r.id}.json' == name ? r : null;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Written beside and moved over, so Ember never reads half of it.
  Future<void> write(SaveRequest request) async {
    final file = fileOf(request.id);
    await file.parent.create(recursive: true);
    final side = File('${file.path}.new');
    await side.writeAsString(jsonEncode(request.toJson()), flush: true);
    await side.rename(file.path);
  }

  Future<void> remove(String id) => _delete(fileOf(id));

  Future<void> removeAll() async {
    try {
      if (await folder.exists()) await folder.delete(recursive: true);
    } on FileSystemException {
      return;
    }
  }

  static Future<void> _delete(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } on FileSystemException {
      return;
    }
  }
}
