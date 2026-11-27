import 'library_snapshot.dart';

/// How far preparing a clip got, as Ember writes it for the companion and
/// for its own settings page.
enum PrepareState { waiting, working, ready, failed }

/// The part of the work under way.
enum PrepareStep { frames, screen, speech, style }

/// What became of one kind of text while a clip was prepared.
enum PreparePart {
  /// Read or transcribed now.
  done,

  /// Saved in Ember before this preparing.
  had,

  /// The subtitles the server keeps beside the file, read now. Apart from
  /// [had] because before preparing the clip had no transcript in Ember,
  /// and an assistant told "it was there already" took the two answers
  /// for a contradiction. A companion older than this value reads it as
  /// not tried, until its assistant starts the new one.
  server,

  /// Turned off or not set up in Ember, so not tried.
  off,

  /// Tried, and there was none: no speech, or nothing written on screen.
  none,

  failed,
}

/// Why preparing a clip did not finish.
enum PrepareFailure {
  /// Neither on this computer nor reachable on the server.
  noSource,

  /// Its pictures could not be taken.
  frames,

  /// Stopped by the user.
  stopped,

  /// Ember closed while it worked.
  closed,

  /// More requests than Ember takes in an hour.
  tooMany,
}

/// One clip's preparation: where it stands, and the frames it left.
///
/// Frames are kept as single pictures and as sheets of up to nine, each
/// named by a number Ember chose; the companion builds every path itself
/// from the clip id and those numbers.
class PrepareStatus {
  const PrepareStatus({
    required this.clip,
    required this.state,
    required this.askedAt,
    this.step,
    this.percent = 0,
    this.failure,
    this.preparedAt,
    this.expiresAt,
    this.frames = const [],
    this.sheets = const [],
    this.speech,
    this.screen,
    this.styleAsked = false,
    this.style,
  });

  final String clip;
  final PrepareState state;
  final DateTime askedAt;
  final PrepareStep? step;
  final int percent;
  final PrepareFailure? failure;
  final DateTime? preparedAt;

  /// When its frames are erased. Past it they count as gone, even while
  /// Ember is closed and has not erased them yet.
  final DateTime? expiresAt;

  /// The second of each frame, in milliseconds, in order.
  final List<int> frames;

  /// Each sheet's frames, by millisecond, left to right and top to bottom.
  final List<List<int>> sheets;

  final PreparePart? speech;
  final PreparePart? screen;

  /// Whether the assistant asked for the clip's style card too.
  final bool styleAsked;

  /// What became of the style card: [PreparePart.done] when it was made,
  /// [PreparePart.none] for a clip with no picture to measure.
  final PreparePart? style;

  bool isExpired(DateTime now) =>
      expiresAt != null && !now.isBefore(expiresAt!);

  PrepareStatus copyWith({
    PrepareState? state,
    PrepareStep? step,
    int? percent,
    PrepareFailure? failure,
    DateTime? preparedAt,
    DateTime? expiresAt,
    List<int>? frames,
    List<List<int>>? sheets,
    PreparePart? speech,
    PreparePart? screen,
    bool? styleAsked,
    PreparePart? style,
  }) => PrepareStatus(
    clip: clip,
    state: state ?? this.state,
    askedAt: askedAt,
    step: step ?? this.step,
    percent: percent ?? this.percent,
    failure: failure ?? this.failure,
    preparedAt: preparedAt ?? this.preparedAt,
    expiresAt: expiresAt ?? this.expiresAt,
    frames: frames ?? this.frames,
    sheets: sheets ?? this.sheets,
    speech: speech ?? this.speech,
    screen: screen ?? this.screen,
    styleAsked: styleAsked ?? this.styleAsked,
    style: style ?? this.style,
  );

  static const schema = 1;

  Map<String, Object> toJson() => {
    'schema': schema,
    'clip': clip,
    'state': state.name,
    'askedAt': askedAt.toUtc().toIso8601String(),
    if (step case final s?) 'step': s.name,
    'percent': percent,
    if (failure case final f?) 'failure': f.name,
    if (preparedAt case final p?) 'preparedAt': p.toUtc().toIso8601String(),
    if (expiresAt case final e?) 'expiresAt': e.toUtc().toIso8601String(),
    if (frames.isNotEmpty) 'frames': frames,
    if (sheets.isNotEmpty) 'sheets': sheets,
    if (speech case final s?) 'speech': s.name,
    if (screen case final s?) 'screen': s.name,
    if (styleAsked) 'styleAsked': true,
    if (style case final s?) 'style': s.name,
  };

  /// Null for anything Ember did not write: a newer schema, a missing or
  /// malformed field, a clip id that is not one.
  static PrepareStatus? fromJson(Object? raw) {
    if (raw is! Map || raw['schema'] != schema) return null;
    final clip = raw['clip'];
    final state = _enum(PrepareState.values, raw['state']);
    final asked = _time(raw['askedAt']);
    if (clip is! String || !SnapshotClip.isClipId(clip)) return null;
    if (state == null || asked == null) return null;
    final percent = raw['percent'];
    return PrepareStatus(
      clip: clip,
      state: state,
      askedAt: asked,
      step: _enum(PrepareStep.values, raw['step']),
      percent: percent is int ? percent.clamp(0, 100) : 0,
      failure: _enum(PrepareFailure.values, raw['failure']),
      preparedAt: _time(raw['preparedAt']),
      expiresAt: _time(raw['expiresAt']),
      frames: _numbers(raw['frames']),
      sheets: [
        if (raw['sheets'] case final List list)
          for (final s in list.take(PrepareLimits.maxSheets)) _numbers(s),
      ],
      speech: _enum(PreparePart.values, raw['speech']),
      screen: _enum(PreparePart.values, raw['screen']),
      styleAsked: raw['styleAsked'] == true,
      style: _enum(PreparePart.values, raw['style']),
    );
  }

  static T? _enum<T extends Enum>(List<T> values, Object? name) =>
      name is String ? values.asNameMap()[name] : null;

  static DateTime? _time(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toUtc() : null;

  static List<int> _numbers(Object? v) => [
    if (v is List)
      for (final n in v.take(PrepareLimits.maxFrames))
        if (n is int && n >= 0) n,
  ];
}

/// The fixed limits of preparing clips. Not settings: they bound what an
/// assistant can make Ember do and keep on disk.
abstract final class PrepareLimits {
  /// How long frames stay on the computer after a clip is prepared.
  static const frameLife = Duration(hours: 24);

  /// The most all prepared frames may take together; the oldest go first.
  static const maxBytes = 500 * 1024 * 1024;

  /// A request Ember did not pick up by then is dropped: it was written
  /// while Ember was closed, and the assistant has long stopped waiting.
  static const requestLife = Duration(minutes: 10);

  /// The most requests Ember starts in an hour.
  static const perHour = 30;

  /// One frame each three seconds: enough for the steps of a reel, as
  /// measured on two reels from the owner's library on 2026-11-13.
  static const finest = Duration(seconds: 3);

  /// The most frames of one clip an assistant is shown.
  static const maxFrames = 90;

  /// The most frames taken from one clip to pick [maxFrames] from: three
  /// times as many, so a long clip's short scenes are there to be picked.
  static const maxCandidates = 270;

  static const perSheet = 9;
  static const maxSheets = 10;

  /// The most sheets one call returns.
  static const sheetsPerCall = 3;

  /// How long Ember's sign of life lasts; it renews it well within this.
  static const aliveFor = Duration(seconds: 45);

  /// Past these sizes a file is not one Ember wrote.
  static const maxStatusBytes = 64 * 1024;
  static const maxPictureBytes = 4 * 1024 * 1024;

  /// The time between two frames taken from a clip of [length]: every
  /// [finest] up to four and a half minutes, then spread to [maxCandidates].
  static Duration step(Duration length) {
    final spread = Duration(
      milliseconds: (length.inMilliseconds / maxCandidates).ceil(),
    );
    return spread > finest ? spread : finest;
  }

  /// Whether a clip of [length] gives more frames than are shown, so each
  /// is only a candidate to pick scene changes from: such a clip's frames
  /// are taken at the nearest keyframe, by several engines at once. Up to
  /// four and a half minutes they are all shown, so taken exactly.
  static bool candidatesOnly(Duration length) =>
      (length.inMilliseconds / step(length).inMilliseconds).ceil() > maxFrames;
}
