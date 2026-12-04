part of 'look_files.dart';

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
