import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';

/// Where the AI's tagging of the library stands, for the page and its
/// progress bar.
final class AutoTagWork {
  const AutoTagWork({
    this.running = false,
    this.done = 0,
    this.total = 0,
    this.paused = false,
    this.failure,
    this.waiting = 0,
    this.busy = const {},
    this.last,
    this.scope,
  });

  /// The whole library is being tagged.
  final bool running;
  final int done;
  final int total;

  /// Stopped by the user half way: what was done is kept.
  final bool paused;

  /// Why the last run stopped, shown on the page: never in silence.
  final AiFailure? failure;

  /// New clips past today's cap, waiting for the user's yes.
  final int waiting;

  /// Single clips being tagged now, by canonical URL.
  final Set<String> busy;
  final AutoTagRun? last;

  /// Where a "tag these again" was asked, for that place's line;
  /// null for the whole library's run.
  final String? scope;

  AutoTagWork copyWith({
    bool? running,
    int? done,
    int? total,
    bool? paused,
    AiFailure? failure,
    bool clearFailure = false,
    int? waiting,
    Set<String>? busy,
    AutoTagRun? last,
    String? scope,
    bool clearScope = false,
  }) => AutoTagWork(
    running: running ?? this.running,
    done: done ?? this.done,
    total: total ?? this.total,
    paused: paused ?? this.paused,
    failure: clearFailure ? null : failure ?? this.failure,
    waiting: waiting ?? this.waiting,
    busy: busy ?? this.busy,
    last: last ?? this.last,
    scope: clearScope ? null : scope ?? this.scope,
  );
}

/// What "try on five" found, and what it really cost.
typedef TryFive = ({
  List<(LibraryItem, List<AutoTag>)> clips,
  int spent,
  AutoTagEstimate rest,
});
