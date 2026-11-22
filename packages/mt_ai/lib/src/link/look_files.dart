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

  /// The longest stretch whose frames are [finest] apart.
  static int get finestSpan => (maxFrames - 1) * finest.inSeconds;

  /// How long a look is kept, as prepared frames are.
  static const life = Duration(hours: 24);

  /// Looks taken in an hour: each is a few seconds of the computer's time.
  static const perHour = 60;

  static const maxStatusBytes = 16 * 1024;

  /// The longest side of a zoomed part: assistants shrink a larger picture
  /// to about this before they see it, so more pixels would be lost.
  static const zoomLargest = 1568;
}

/// A part of one frame, seen at the clip's own resolution. A prepared frame
/// is at most 1280 pixels across, so a 4K screen recording's code or a
/// slide's footnote is a few pixels high on it; a quarter of the frame at
/// full resolution is four times as sharp, and stays under what an
/// assistant shrinks. Halves and quarters by name, so an assistant can say
/// which part of a sheet it could not read.
enum LookRegion {
  whole('whole', 0, 0, 1, 1),
  top('top', 0, 0, 1, .5),
  bottom('bottom', 0, .5, 1, .5),
  left('left', 0, 0, .5, 1),
  right('right', .5, 0, .5, 1),
  topLeft('top_left', 0, 0, .5, .5),
  topRight('top_right', .5, 0, .5, .5),
  bottomLeft('bottom_left', 0, .5, .5, .5),
  bottomRight('bottom_right', .5, .5, .5, .5),
  center('center', .25, .25, .5, .5);

  const LookRegion(this.wire, this.x, this.y, this.across, this.down);

  /// Its name in a tool's arguments and in the shared files.
  final String wire;

  /// Where it starts and how much it covers, as shares of the frame's
  /// width ([x], [across]) and height ([y], [down]).
  final double x, y, across, down;

  static LookRegion? fromWire(Object? name) {
    for (final r in values) {
      if (r.wire == name) return r;
    }
    return null;
  }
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
    this.region,
    this.sourceWidth,
    this.sourceHeight,
  });

  static const schema = 1;

  final String clip;
  final int fromMs, toMs;
  final DateTime askedAt;
  final LookState state;

  /// The moments on the sheet, in milliseconds.
  final List<int> frames;
  final LookFailure? failure;

  /// Set for a zoomed part of the one frame at [fromMs], null for a sheet.
  final LookRegion? region;

  /// The clip's own frame size, for a zoomed part.
  final int? sourceWidth, sourceHeight;

  bool covers(int from, int to, [LookRegion? part]) =>
      fromMs == from && toMs == to && region == part;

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
    if (region case final r?) 'region': r.wire,
    if ((sourceWidth, sourceHeight) case (final w?, final h?)) 'source': [w, h],
  };

  static LookStatus? fromJson(Object? raw) {
    if (raw is! Map || raw['schema'] != schema) return null;
    final (clip, from, to) = (raw['clip'], raw['fromMs'], raw['toMs']);
    final at = DateTime.tryParse('${raw['askedAt']}');
    final state = LookState.values.asNameMap()[raw['state']];
    if (clip is! String || from is! int || to is! int) return null;
    if (at == null || state == null) return null;
    final frames = raw['frames'];
    final region = LookRegion.fromWire(raw['region']);
    // A part this companion does not know is not the one it asked for.
    if (raw['region'] != null && region == null) return null;
    final (w, h) = switch (raw['source']) {
      [final int w, final int h] => (w, h),
      _ => (null, null),
    };
    return LookStatus(
      clip: clip,
      fromMs: from,
      toMs: to,
      askedAt: at.toUtc(),
      state: state,
      frames: frames is List ? [...frames.whereType<int>()] : const [],
      failure: LookFailure.values.asNameMap()[raw['failure']],
      region: region,
      sourceWidth: w,
      sourceHeight: h,
    );
  }
}

/// A request for a look, as the companion wrote it: a stretch, or with a
/// [region] a part of the one frame at `fromMs`, which `toMs` equals.
typedef LookRequest = ({
  String clip,
  int fromMs,
  int toMs,
  DateTime at,
  LookRegion? region,
});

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

  File zoomOf(String clip) => File(_join([folderOf(clip).path, 'zoom.jpg']));

  /// Where Ember's engine writes a look's frames before the sheet is made.
  Directory rawOf(String clip) =>
      Directory(_join([folderOf(clip).path, 'raw']));

  File requestOf(String clip) =>
      File(_join([inbox.path, '${_checked(clip)}.json']));

  /// Asks for a look at [clip] from [fromMs] to [toMs], or for [region] of
  /// its frame at [fromMs]; a new one for the same clip replaces the last.
  Future<void> request(
    String clip,
    int fromMs,
    int toMs,
    DateTime now, {
    LookRegion? region,
  }) async {
    final file = requestOf(clip);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'clip': clip,
        'fromMs': fromMs,
        'toMs': toMs,
        'at': now.toUtc().toIso8601String(),
        if (region != null) 'region': region.wire,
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
      final region = LookRegion.fromWire(raw['region']);
      if (raw['region'] != null && region == null) return null;
      // A zoomed part is of one moment; a stretch runs somewhere.
      if (from < 0 || (region == null ? to <= from : to != from)) return null;
      if (to - from > LookLimits.maxSpan.inMilliseconds) return null;
      return (
        clip: clip,
        fromMs: from,
        toMs: to,
        at: at.toUtc(),
        region: region,
      );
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
