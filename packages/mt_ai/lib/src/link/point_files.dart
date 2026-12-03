import 'dart:convert';
import 'dart:io';

import 'library_snapshot.dart';
import 'save_requests.dart' show SaveRequest;
import 'whole_file.dart';

abstract final class PointLimits {
  /// Clips one request may point at: a list the user can still look over.
  static const maxClips = 50;

  /// Clips of the user's choice written for the assistant. A choice made
  /// with Ctrl+A in a large library is cut here, and the file says so.
  static const maxSelected = 1000;

  /// A request older than this is not acted on: the user has moved on.
  static const requestLife = Duration(minutes: 2);

  /// How long Ember's sign of life lasts; it renews it well within this.
  static const aliveFor = Duration(seconds: 45);

  /// Past these sizes a file is not one Ember or the companion wrote.
  static const maxSelectedBytes = 64 * 1024;
  static const maxRequestBytes = 8 * 1024;
}

/// Where the clips the user chose came from: several chosen in the
/// library, or none chosen and one playing.
enum SelectedFrom { selection, player }

/// The clips the user has chosen in Ember, as Ember wrote them for the
/// assistant: only clips of the snapshot, and the companion checks each
/// against it again before naming one.
class SelectedClips {
  SelectedClips({
    required this.writtenAt,
    required this.from,
    required List<String> clips,
    this.truncated = false,
  }) : clips = List.unmodifiable(clips);

  static const schema = 1;

  final DateTime writtenAt;
  final SelectedFrom from;
  final List<String> clips;

  /// More were chosen than [PointLimits.maxSelected].
  final bool truncated;

  String encode() => jsonEncode({
    'schema': schema,
    'writtenAt': writtenAt.toUtc().toIso8601String(),
    'from': from.name,
    'clips': clips,
    if (truncated) 'truncated': true,
  });

  /// Null for anything this version would not have written: the folder is
  /// one any program on the computer can write to.
  static SelectedClips? decode(String text) {
    final Object? raw;
    try {
      raw = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (raw is! Map) return null;
    final version = raw['schema'], list = raw['clips'];
    final at = DateTime.tryParse('${raw['writtenAt']}');
    final from = SelectedFrom.values.asNameMap()[raw['from']];
    if (version is! int || version > schema || at == null || from == null) {
      return null;
    }
    if (list is! List || list.length > PointLimits.maxSelected) return null;
    final ids = <String>[
      ...{
        for (final c in list)
          if (c is String && SnapshotClip.isClipId(c)) c,
      },
    ];
    if (ids.length != list.length) return null;
    return SelectedClips(
      writtenAt: at,
      from: from,
      clips: ids,
      truncated: raw['truncated'] == true,
    );
  }
}

/// A linked assistant asks Ember to show the user some clips: bring its
/// window forward and mark them in the library. It changes nothing, and
/// Ember checks every id against the link scope again.
class PointRequest {
  PointRequest({
    required List<String> clips,
    required this.askedAt,
    this.assistant,
  }) : clips = List.unmodifiable(clips);

  final List<String> clips;
  final DateTime askedAt;

  /// The name the assistant gave when it connected, when it gave one.
  final String? assistant;

  Map<String, Object?> toJson() => {
    'clips': clips,
    'at': askedAt.toUtc().toIso8601String(),
    'assistant': ?assistant,
  };

  static PointRequest? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final list = raw['clips'], at = DateTime.tryParse('${raw['at']}');
    if (list is! List || at == null) return null;
    final ids = <String>[
      ...{
        for (final c in list)
          if (c is String && SnapshotClip.isClipId(c)) c,
      },
    ];
    if (ids.isEmpty ||
        ids.length != list.length ||
        ids.length > PointLimits.maxClips) {
      return null;
    }
    final who = raw['assistant'];
    return PointRequest(
      clips: ids,
      askedAt: at,
      assistant: who is String ? SaveRequest.assistantName(who) : null,
    );
  }
}

/// The files the companion and Ember share for pointing, all inside
/// `link` in Ember's data folder. Ember writes the user's choice and its
/// sign of life; the companion writes the one request to point.
class PointFiles {
  PointFiles(this.dataDir);

  final Directory dataDir;

  String get _link => _join([dataDir.path, 'link']);

  /// The clips the user has chosen; there only while the link is on and
  /// something is chosen.
  File get selected => File(_join([_link, 'selected.json']));

  /// Rewritten by Ember while it is open and the link is on.
  File get alive => File(_join([_link, 'link.alive']));

  Directory get inbox => Directory(_join([_link, 'point']));

  /// One request at a time: pointing again replaces what waits.
  File get request => File(_join([inbox.path, requestName]));

  static const requestName = 'request.json';

  Future<SelectedClips?> readSelected() async {
    try {
      if (await selected.length() > PointLimits.maxSelectedBytes) return null;
      return SelectedClips.decode(await selected.readAsString());
    } on FileSystemException {
      return null;
    }
  }

  /// Written beside and moved over, so the companion never reads half.
  Future<void> writeSelected(SelectedClips s) async {
    await selected.parent.create(recursive: true);
    final side = File('${selected.path}.new');
    await side.writeAsString(s.encode(), flush: true);
    await side.rename(selected.path);
  }

  Future<void> removeSelected() async {
    for (final f in [selected, File('${selected.path}.new')]) {
      try {
        await f.delete();
      } on FileSystemException {
        // Already gone.
      }
    }
  }

  Future<void> writeRequest(PointRequest r) =>
      writeRequestWhole(request, jsonEncode(r.toJson()));

  static Future<PointRequest?> readRequest(File f) async {
    try {
      if (await f.length() > PointLimits.maxRequestBytes) return null;
      return PointRequest.fromJson(jsonDecode(await f.readAsString()));
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<void> markAlive(DateTime now) async {
    await alive.parent.create(recursive: true);
    await alive.writeAsString(now.toUtc().toIso8601String());
  }

  /// Whether Ember said it was open within [PointLimits.aliveFor].
  Future<bool> isAlive(DateTime now) async {
    try {
      final at = DateTime.tryParse((await alive.readAsString()).trim());
      return at != null && now.difference(at) < PointLimits.aliveFor;
    } on FileSystemException {
      return false;
    }
  }
}

String _join(List<String> parts) => parts.join(Platform.pathSeparator);
