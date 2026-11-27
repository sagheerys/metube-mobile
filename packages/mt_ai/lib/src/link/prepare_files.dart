import 'dart:convert';
import 'dart:io';

import 'library_snapshot.dart';
import 'prepare_status.dart';
import 'style_card.dart';
import 'whole_file.dart';

/// The files the companion and Ember share to prepare clips, all inside
/// `link` in Ember's data folder. The companion only writes requests;
/// Ember reads them, does the work and writes the rest.
class PrepareFiles {
  PrepareFiles(this.dataDir);

  final Directory dataDir;

  String get _link => _join([dataDir.path, 'link']);

  Directory get inbox => Directory(_join([_link, 'inbox']));

  Directory get prepared => Directory(_join([_link, 'prepared']));

  /// Rewritten by Ember while it is open and lets clips be prepared.
  File get alive => File(_join([_link, 'ember.alive']));

  File requestOf(String clip) =>
      File(_join([inbox.path, '${_checked(clip)}.json']));

  Directory folderOf(String clip) =>
      Directory(_join([prepared.path, _checked(clip)]));

  File statusOf(String clip) =>
      File(_join([folderOf(clip).path, 'status.json']));

  File frameOf(String clip, int ms) =>
      File(_join([folderOf(clip).path, 'frame_${_count(ms)}.jpg']));

  File sheetOf(String clip, int index) =>
      File(_join([folderOf(clip).path, 'sheet_${_count(index)}.jpg']));

  /// The clip's style card, kept with its frames and erased with them.
  File styleOf(String clip) => File(_join([folderOf(clip).path, 'style.json']));

  /// One burst of the style card: its frames as one picture.
  File burstOf(String clip, int index) =>
      File(_join([folderOf(clip).path, 'burst_${_count(index)}.jpg']));

  /// The clip a request file asks for, or null for any other name.
  static String? clipOfRequest(String fileName) {
    if (!fileName.endsWith('.json')) return null;
    final id = fileName.substring(0, fileName.length - 5);
    return SnapshotClip.isClipId(id) ? id : null;
  }

  /// Asks Ember to prepare [clip], and with [style] to measure its style
  /// too. Asking again for the same clip replaces the request rather than
  /// queueing a second one.
  Future<void> request(String clip, DateTime now, {bool style = false}) =>
      writeRequestWhole(
        requestOf(clip),
        jsonEncode({
          'clip': clip,
          'at': now.toUtc().toIso8601String(),
          if (style) 'style': true,
        }),
      );

  Future<StyleCard?> readStyle(String clip) async {
    final file = styleOf(clip);
    try {
      if (await file.length() > StyleLimits.maxCardBytes) return null;
      return StyleCard.fromJson(jsonDecode(await file.readAsString()));
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Written beside and moved over, as the status is.
  Future<void> writeStyle(String clip, StyleCard card) async {
    final file = styleOf(clip);
    await file.parent.create(recursive: true);
    final side = File('${file.path}.new');
    await side.writeAsString(jsonEncode(card.toJson()), flush: true);
    await _moveOver(side, file);
  }

  Future<PrepareStatus?> readStatus(String clip) async {
    final file = statusOf(clip);
    try {
      if (await file.length() > PrepareLimits.maxStatusBytes) return null;
      final status = PrepareStatus.fromJson(
        jsonDecode(await file.readAsString()),
      );
      return status?.clip == clip ? status : null;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Written beside and moved over, so a reader never sees half of it.
  Future<void> writeStatus(PrepareStatus status) async {
    final file = statusOf(status.clip);
    await file.parent.create(recursive: true);
    final side = File('${file.path}.new');
    await side.writeAsString(jsonEncode(status.toJson()), flush: true);
    await _moveOver(side, file);
  }

  /// Moves [side] over [file]. Windows refuses to replace a file another
  /// program has open, and the companion reads the status every half
  /// second: a refusal for the moment of that read is tried again, or the
  /// last status written, the one that says the clip is ready, is lost.
  static Future<void> _moveOver(File side, File file) async {
    for (var tries = 1; ; tries++) {
      try {
        await side.rename(file.path);
        return;
      } on FileSystemException {
        if (tries == _moveTries) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }
  }

  static const _moveTries = 25;

  Future<void> markAlive(DateTime now) async {
    await alive.parent.create(recursive: true);
    await alive.writeAsString(now.toUtc().toIso8601String());
  }

  /// Whether Ember said it was open within [PrepareLimits.aliveFor].
  Future<bool> isAlive(DateTime now) async {
    try {
      final at = DateTime.tryParse((await alive.readAsString()).trim());
      return at != null && now.difference(at) < PrepareLimits.aliveFor;
    } on FileSystemException {
      return false;
    }
  }

  /// A picture's bytes, or null when it is missing or too large to be one
  /// Ember wrote.
  static Future<List<int>?> readPicture(File file) async {
    try {
      if (await file.length() > PrepareLimits.maxPictureBytes) return null;
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  static String _checked(String clip) {
    if (!SnapshotClip.isClipId(clip)) {
      throw ArgumentError.value(clip, 'clip', 'not a clip id');
    }
    return clip;
  }

  static String _count(int n) {
    if (n < 0) throw ArgumentError.value(n, 'n', 'negative');
    return '$n'.padLeft(9, '0');
  }
}

String _join(List<String> parts) => parts.join(Platform.pathSeparator);
