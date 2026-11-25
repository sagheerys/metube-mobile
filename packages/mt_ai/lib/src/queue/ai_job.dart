import '../provider/ai_failure.dart';

/// Where a job stands. Every job ends in one the user can see: done,
/// failed with a reason, or cancelled; or waits, saying for what.
enum AiJobState { waiting, running, done, failed, cancelled }

/// One piece of work for a model: a task on one clip in one language, with
/// the provider and model it was given when it was added. Changing the
/// provider later applies to jobs added later; this one keeps its own.
final class AiJob {
  const AiJob({
    required this.id,
    required this.task,
    required this.canonicalUrl,
    required this.language,
    required this.host,
    required this.model,
    required this.createdAt,
    this.source,
    this.state = AiJobState.waiting,
    this.attempts = 0,
    this.failure,
    this.failureDetails,
    this.nextAt,
    this.heartbeatAt,
    this.interrupted = false,
    this.automatic = false,
    this.held = false,
    this.approved = false,
    this.batch,
  });

  final String id;
  final String task;
  final String canonicalUrl;
  final String language;

  /// The text source it reads, when the task reads one.
  final String? source;
  final String host;
  final String model;
  final DateTime createdAt;
  final AiJobState state;

  /// How many times it was tried.
  final int attempts;
  final AiFailureKind? failure;

  /// The technical line of its last failure, for "copy error details".
  final String? failureDetails;

  /// Not before this.
  final DateTime? nextAt;

  /// The last sign of life while running. A running job without a recent
  /// one was cut short (the app closed, the phone slept) and runs again.
  final DateTime? heartbeatAt;

  /// It was running when the app went away, and was put back to wait.
  final bool interrupted;

  /// Added by a rule (a new clip arrived), not by a tap: counted against
  /// the daily cap on automatic work.
  final bool automatic;

  /// Over the daily cap, waiting for the user's yes. Never picked to run
  /// until [approved].
  final bool held;

  /// The user said yes to it beyond the cap.
  final bool approved;

  /// The library batch it belongs to, when the user asked for a folder,
  /// a list or the whole library at once; null for a single clip.
  final String? batch;

  /// Two jobs with one key never run side by side: a second request joins
  /// the first.
  String get key => '$task|$canonicalUrl|$language|${source ?? ''}';

  bool get active => state == AiJobState.waiting || state == AiJobState.running;

  AiJob copyWith({
    AiJobState? state,
    int? attempts,
    AiFailureKind? failure,
    String? failureDetails,
    DateTime? nextAt,
    DateTime? heartbeatAt,
    bool? interrupted,
    bool? held,
    bool? approved,
    bool clearFailure = false,
  }) => AiJob(
    id: id,
    task: task,
    canonicalUrl: canonicalUrl,
    language: language,
    host: host,
    model: model,
    createdAt: createdAt,
    source: source,
    state: state ?? this.state,
    attempts: attempts ?? this.attempts,
    failure: clearFailure ? null : failure ?? this.failure,
    failureDetails: clearFailure ? null : failureDetails ?? this.failureDetails,
    nextAt: nextAt ?? this.nextAt,
    heartbeatAt: heartbeatAt ?? this.heartbeatAt,
    interrupted: interrupted ?? this.interrupted,
    automatic: automatic,
    held: held ?? this.held,
    approved: approved ?? this.approved,
    batch: batch,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'task': task,
    'url': canonicalUrl,
    'lang': language,
    'source': ?source,
    'host': host,
    'model': model,
    'created': createdAt.toUtc().toIso8601String(),
    'state': state.name,
    'attempts': attempts,
    'failure': ?failure?.name,
    'details': ?failureDetails,
    'next': ?nextAt?.toUtc().toIso8601String(),
    'beat': ?heartbeatAt?.toUtc().toIso8601String(),
    if (interrupted) 'interrupted': true,
    if (automatic) 'auto': true,
    if (held) 'held': true,
    if (approved) 'approved': true,
    'batch': ?batch,
  };

  static AiJob? fromJson(Object? raw) {
    if (raw is! Map) return null;
    String? s(String k) => raw[k] is String ? raw[k] as String : null;
    final id = s('id'), task = s('task'), url = s('url'), lang = s('lang');
    final host = s('host'), model = s('model');
    final created = DateTime.tryParse(s('created') ?? '');
    if (id == null || task == null || url == null || lang == null) return null;
    if (host == null || model == null || created == null) return null;
    return AiJob(
      id: id,
      task: task,
      canonicalUrl: url,
      language: lang,
      source: s('source'),
      host: host,
      model: model,
      createdAt: created,
      state: AiJobState.values.asNameMap()[s('state')] ?? AiJobState.waiting,
      attempts: raw['attempts'] is int ? raw['attempts'] as int : 0,
      failure: AiFailureKind.values.asNameMap()[s('failure')],
      failureDetails: s('details'),
      nextAt: DateTime.tryParse(s('next') ?? ''),
      heartbeatAt: DateTime.tryParse(s('beat') ?? ''),
      interrupted: raw['interrupted'] == true,
      automatic: raw['auto'] == true,
      held: raw['held'] == true,
      approved: raw['approved'] == true,
      batch: s('batch'),
    );
  }
}

/// Why the whole queue stopped, and until when if it resumes by itself.
typedef AiQueueStop = ({
  AiFailureKind kind,
  DateTime at,
  DateTime? until,
  AiBlockedBy? blockedBy,
});
