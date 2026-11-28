import 'dart:convert';
import 'dart:io';

import 'library_snapshot.dart';
import 'prepare_files.dart';
import 'prepare_status.dart';
import 'whole_file.dart';

/// Several clips an assistant asked to study together, picked by one of
/// the user's tags or listed, so Ember shows them under one heading with
/// one shared card. The companion writes it into a folder any program on
/// the computer can write to, so [fromJson] keeps nothing it cannot check.
class StyleReferences {
  const StyleReferences({required this.clips, required this.askedAt, this.tag});

  /// The tag the clips were picked by; null for a list.
  final String? tag;

  /// In the order they were picked, which is the order shown.
  final List<String> clips;
  final DateTime askedAt;

  String get id => idFor(tag: tag, clips: clips);

  /// The same tag, or the same clips in any order, name the same request:
  /// asking again replaces it rather than adding a second heading.
  static String idFor({String? tag, required List<String> clips}) {
    final key = tag != null
        ? 'tag\n${tag.trim().toLowerCase()}'
        : 'list\n${([...clips]..sort()).join(',')}';
    // 64-bit FNV-1a, its offset basis built from two halves (see the
    // transcript store for why a single literal is avoided).
    var hash = (0xcbf29ce4 << 32) | 0x84222325;
    for (final byte in utf8.encode(key)) {
      hash ^= byte;
      hash *= 0x100000001b3;
    }
    String half(int v) => v.toRadixString(16).padLeft(8, '0');
    return 'r_${half(hash >>> 32)}${half(hash & 0xFFFFFFFF)}';
  }

  static bool isId(String id) => _id.hasMatch(id);
  static final _id = RegExp(r'^r_[0-9a-f]{16}$');

  /// A tag as the user could have written it: short, on one line.
  static bool isTag(String tag) =>
      tag.trim().isNotEmpty &&
      tag.length <= ReferenceLimits.maxTag &&
      !_control.hasMatch(tag);
  static final _control = RegExp(r'[\x00-\x1F\x7F]');

  Map<String, Object> toJson() => {
    'tag': ?tag,
    'clips': clips,
    'at': askedAt.toUtc().toIso8601String(),
  };

  static StyleReferences? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final at = DateTime.tryParse('${raw['at']}')?.toUtc();
    final list = raw['clips'], tag = raw['tag'];
    if (at == null || list is! List) return null;
    if (tag != null && (tag is! String || !isTag(tag))) return null;
    final clips = <String>[];
    for (final c in list) {
      if (c is! String || !SnapshotClip.isClipId(c) || clips.contains(c)) {
        return null;
      }
      clips.add(c);
    }
    if (clips.length < ReferenceLimits.least ||
        clips.length > ReferenceLimits.most) {
      return null;
    }
    return StyleReferences(clips: clips, askedAt: at, tag: tag as String?);
  }
}

abstract final class ReferenceLimits {
  /// A shared style needs two clips; three to five work best.
  static const least = 2;

  /// The owner's choice (2026-11-27): five clips in one request at most.
  static const most = 5;
  static const maxTag = 60;
  static const maxFileBytes = 4096;
}

/// The requests' files, in `link/references`, beside the prepared clips.
extension ReferenceFiles on PrepareFiles {
  Directory get references => Directory(
    '${dataDir.path}${Platform.pathSeparator}link'
    '${Platform.pathSeparator}references',
  );

  File referencesOf(String id) {
    if (!StyleReferences.isId(id)) {
      throw ArgumentError.value(id, 'id', 'not a references id');
    }
    return File('${references.path}${Platform.pathSeparator}$id.json');
  }

  Future<void> writeReferences(StyleReferences r) =>
      writeRequestWhole(referencesOf(r.id), jsonEncode(r.toJson()));

  /// Every request asked within [PrepareLimits.frameLife], newest first.
  /// Ember's to call: one older than that, or one it cannot read, is
  /// deleted on the way, as its clips' frames are.
  Future<List<StyleReferences>> readReferences(DateTime now) async {
    final kept = <StyleReferences>[];
    try {
      if (!await references.exists()) return kept;
      await for (final e in references.list()) {
        if (e is! File) continue;
        final name = e.uri.pathSegments.last;
        final id = name.endsWith('.json')
            ? name.substring(0, name.length - 5)
            : '';
        final r = StyleReferences.isId(id) ? await _read(e) : null;
        if (r == null ||
            r.id != id ||
            now.difference(r.askedAt) > PrepareLimits.frameLife) {
          await _drop(e);
          continue;
        }
        kept.add(r);
      }
    } on FileSystemException {
      return kept;
    }
    return kept..sort((a, b) => b.askedAt.compareTo(a.askedAt));
  }

  /// Deletes every request, with "erase the temporary frames".
  Future<void> eraseReferences() async {
    try {
      if (await references.exists()) await references.delete(recursive: true);
    } on FileSystemException {
      // Tried again on the next erase or when it ages out.
    }
  }

  static Future<StyleReferences?> _read(File file) async {
    try {
      if (await file.length() > ReferenceLimits.maxFileBytes) return null;
      return StyleReferences.fromJson(jsonDecode(await file.readAsString()));
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  static Future<void> _drop(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // Held by a reader for now; dropped on the next read.
    }
  }
}
