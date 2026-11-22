import 'dart:convert';
import 'dart:io';

import 'library_snapshot.dart';

/// A closer look at a stretch of a clip: frames taken there on request,
/// from one second to another, because the frames prepared for the whole
/// clip are spread too thin for what happens between them. An assistant
/// reading the transcript finds the moment ("let's move on to our last
/// tool", at 806 s) and asks to see it. Only Ember can take frames, so the
/// companion writes a request here and reads the sheet Ember writes back,
/// as it does to prepare a clip, in folders of their own: the preparing
/// worker removes anything it does not recognise from its inbox, and
/// clears a clip's folder when it prepares it again.
abstract final class LookLimits {
  /// The longest stretch one look covers.
  static const maxSpan = Duration(seconds: 120);

  /// Frames in one look: one sheet.
  static const maxFrames = 9;

  /// The closest two frames of a look.
  static const finest = Duration(seconds: 1);

  /// How long a look is kept, as prepared frames are.
  static const life = Duration(hours: 24);

  /// Looks taken in an hour: each is a few seconds of the computer's time.
  static const perHour = 60;

  static const maxStatusBytes = 16 * 1024;
}

/// The moments, in milliseconds, a look from [fromMs] to [toMs] takes:
/// up to [LookLimits.maxFrames], no closer than [LookLimits.finest], the
/// first at [fromMs].
List<int> lookMoments(int fromMs, int toMs) {
  if (toMs <= fromMs) return [fromMs];
  final even = (toMs - fromMs) / (LookLimits.maxFrames - 1);
  final step = even < LookLimits.finest.inMilliseconds
      ? LookLimits.finest.inMilliseconds
      : even.ceil();
  return [for (var t = fromMs; t <= toMs; t += step) t];
}

enum LookState { working, ready, failed }

/// Why a look did not finish.
enum LookFailure {
  /// Neither on this computer nor reachable on the server.
  noSource,

  /// No frame could be taken there.
  frames,

  /// Sound only.
  noPicture,

  /// Over [LookLimits.perHour].
  tooMany,
}

/// Where one look stands, written by Ember for the companion.
class LookStatus {
  const LookStatus({
    required this.clip,
    required this.fromMs,
    required this.toMs,
    required this.askedAt,
    required this.state,
    this.frames = const [],
    this.failure,
  });

  static const schema = 1;

  final String clip;
  final int fromMs, toMs;
  final DateTime askedAt;
  final LookState state;

  /// The moments on the sheet, in milliseconds.
  final List<int> frames;
  final LookFailure? failure;

  bool covers(int from, int to) => fromMs == from && toMs == to;

  bool isExpired(DateTime now) => now.difference(askedAt) > LookLimits.life;

  Map<String, Object?> toJson() => {
    'schema': schema,
    'clip': clip,
    'fromMs': fromMs,
    'toMs': toMs,
    'askedAt': askedAt.toUtc().toIso8601String(),
    'state': state.name,
    if (frames.isNotEmpty) 'frames': frames,
    if (failure case final f?) 'failure': f.name,
  };

  static LookStatus? fromJson(Object? raw) {
    if (raw is! Map || raw['schema'] != schema) return null;
    final (clip, from, to) = (raw['clip'], raw['fromMs'], raw['toMs']);
    final at = DateTime.tryParse('${raw['askedAt']}');
    final state = LookState.values.asNameMap()[raw['state']];
    if (clip is! String || from is! int || to is! int) return null;
    if (at == null || state == null) return null;
    final frames = raw['frames'];
    return LookStatus(
      clip: clip,
      fromMs: from,
      toMs: to,
      askedAt: at.toUtc(),
      state: state,
      frames: frames is List ? [...frames.whereType<int>()] : const [],
      failure: LookFailure.values.asNameMap()[raw['failure']],
    );
  }
}

/// A request for a look, as the companion wrote it.
typedef LookRequest = ({String clip, int fromMs, int toMs, DateTime at});

/// The files the companion and Ember share for looks, inside `link/looks`
/// in Ember's data folder.
class LookFiles {
  LookFiles(this.dataDir);

  final Directory dataDir;

  String get _root => _join([dataDir.path, 'link', 'looks']);

  Directory get inbox => Directory(_join([_root, 'inbox']));

  Directory get root => Directory(_root);

  Directory folderOf(String clip) => Directory(_join([_root, _checked(clip)]));

  File statusOf(String clip) => File(_join([folderOf(clip).path, 'look.json']));

  File sheetOf(String clip) => File(_join([folderOf(clip).path, 'sheet.jpg']));

  /// Where Ember's engine writes a look's frames before the sheet is made.
  Directory rawOf(String clip) =>
      Directory(_join([folderOf(clip).path, 'raw']));

  File requestOf(String clip) =>
      File(_join([inbox.path, '${_checked(clip)}.json']));

  /// Asks for a look at [clip] from [fromMs] to [toMs]; a new one for the
  /// same clip replaces the last.
  Future<void> request(String clip, int fromMs, int toMs, DateTime now) async {
    final file = requestOf(clip);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'clip': clip,
        'fromMs': fromMs,
        'toMs': toMs,
        'at': now.toUtc().toIso8601String(),
      }),
    );
  }

  /// The request in [file], or null for anything else.
  static Future<LookRequest?> readRequest(File file) async {
    try {
      if (await file.length() > 4096) return null;
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map) return null;
      final (clip, from, to) = (raw['clip'], raw['fromMs'], raw['toMs']);
      final at = DateTime.tryParse('${raw['at']}');
      if (clip is! String || !SnapshotClip.isClipId(clip)) return null;
      if (from is! int || to is! int || at == null) return null;
      if (from < 0 || to <= from) return null;
      if (to - from > LookLimits.maxSpan.inMilliseconds) return null;
      return (clip: clip, fromMs: from, toMs: to, at: at.toUtc());
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<LookStatus?> readStatus(String clip) async {
    final file = statusOf(clip);
    try {
      if (await file.length() > LookLimits.maxStatusBytes) return null;
      final s = LookStatus.fromJson(jsonDecode(await file.readAsString()));
      return s?.clip == clip ? s : null;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Written beside and moved over, so a reader never sees half of it.
  Future<void> writeStatus(LookStatus status) async {
    final file = statusOf(status.clip);
    await file.parent.create(recursive: true);
    final side = File('${file.path}.new');
    await side.writeAsString(jsonEncode(status.toJson()), flush: true);
    await side.rename(file.path);
  }

  static String _checked(String clip) {
    if (!SnapshotClip.isClipId(clip)) {
      throw ArgumentError.value(clip, 'clip', 'not a clip id');
    }
    return clip;
  }
}

String _join(List<String> parts) => parts.join(Platform.pathSeparator);
