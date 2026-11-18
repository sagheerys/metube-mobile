import 'dart:convert';

/// Why a clip's transcription did not finish. Each has its own words on
/// screen and its own way out; none ends silently.
enum SpeechFailure {
  /// The clip is neither on this computer nor reachable on the server.
  noSource,

  /// Its sound could not be read: the server or the file failed.
  audio,

  /// The engine's files are missing or do not match their fingerprints.
  engine,

  /// The model is not on this computer.
  model,

  /// The engine stopped with an error or wrote nothing readable.
  crashed,
}

enum SpeechTaskPhase { waiting, running, failed }

/// One clip in the transcription queue.
class SpeechTask {
  const SpeechTask({
    required this.canonicalUrl,
    required this.title,
    this.phase = SpeechTaskPhase.waiting,
    this.percent,
    this.left,
    this.failure,
  });

  final String canonicalUrl;

  /// Shown in the queue; the library item is looked up again at run time,
  /// so a clip deleted meanwhile is dropped rather than run.
  final String title;
  final SpeechTaskPhase phase;

  /// The engine's own progress while running.
  final int? percent;

  /// The time still expected while running, from this computer's pace.
  final Duration? left;
  final SpeechFailure? failure;

  SpeechTask copyWith({
    SpeechTaskPhase? phase,
    int? percent,
    Duration? left,
    SpeechFailure? failure,
  }) => SpeechTask(
    canonicalUrl: canonicalUrl,
    title: title,
    phase: phase ?? this.phase,
    percent: percent,
    left: left,
    failure: failure,
  );

  /// Kept across restarts: a waiting clip, or one that failed and is
  /// waiting for the user. One running when the app closed is waiting
  /// again, since nothing of a run is kept.
  Map<String, Object> toJson() => {
    'url': canonicalUrl,
    'title': title,
    if (failure case final f? when phase == SpeechTaskPhase.failed)
      'failed': f.name,
  };

  static SpeechTask? fromJson(Object? raw) {
    if (raw case {'url': final String url, 'title': final String title}) {
      final failure = switch (raw['failed']) {
        final String name => SpeechFailure.values.asNameMap()[name],
        _ => null,
      };
      return SpeechTask(
        canonicalUrl: url,
        title: title,
        phase: failure == null
            ? SpeechTaskPhase.waiting
            : SpeechTaskPhase.failed,
        failure: failure,
      );
    }
    return null;
  }

  static String encodeAll(List<SpeechTask> tasks) =>
      jsonEncode([for (final t in tasks) t.toJson()]);

  static List<SpeechTask> decodeAll(String? raw) {
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return [for (final t in list) ?SpeechTask.fromJson(t)];
    } on FormatException {
      return const [];
    }
  }
}

/// The queue as the screens show it.
class SpeechQueueState {
  const SpeechQueueState({
    this.tasks = const [],
    this.paused = false,
    this.silent = const {},
  });

  final List<SpeechTask> tasks;

  /// Stopped by the user from the settings page; goes on when resumed.
  final bool paused;

  /// Clips found to have no speech: shown as such, never queued again
  /// unasked.
  final Set<String> silent;

  SpeechTask? taskOf(String canonicalUrl) {
    for (final t in tasks) {
      if (t.canonicalUrl == canonicalUrl) return t;
    }
    return null;
  }

  SpeechQueueState copyWith({
    List<SpeechTask>? tasks,
    bool? paused,
    Set<String>? silent,
  }) => SpeechQueueState(
    tasks: tasks ?? this.tasks,
    paused: paused ?? this.paused,
    silent: silent ?? this.silent,
  );
}
