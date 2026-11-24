/// One request the user made for many clips at once: summarise, translate
/// or tag a folder, a list or the whole library. Its clips are ordinary
/// jobs in the queue, each marked with the batch's [id]; this record keeps
/// what the jobs alone cannot say once the finished ones have gone: how
/// many there were and how many finished, and whether the user paused it.
final class AiBatch {
  const AiBatch({
    required this.id,
    required this.task,
    required this.scope,
    required this.label,
    required this.language,
    required this.total,
    required this.createdAt,
    this.done = 0,
    this.paused = false,
    this.trial = false,
  });

  final String id;

  /// The job task its clips run, such as `summary` or `translation`.
  final String task;

  /// What it was asked for: `library`, `folder:<name>` or `list:<id>`;
  /// the app finds its progress line by it.
  final String scope;

  /// The folder's or the list's name as shown; empty for the library.
  final String label;

  /// The language written: the card's, or the translation's target.
  final String language;

  /// Clips it was given.
  final int total;
  final DateTime createdAt;

  /// Clips finished, counted as each job ends: done jobs leave the queue.
  final int done;

  /// Held by the user: its jobs wait, and the rest of the queue runs.
  final bool paused;

  /// "Try on five": a sample before the whole folder, whose result and
  /// actual cost the user sees before paying for the rest.
  final bool trial;

  AiBatch copyWith({int? done, bool? paused}) => AiBatch(
    id: id,
    task: task,
    scope: scope,
    label: label,
    language: language,
    total: total,
    createdAt: createdAt,
    done: done ?? this.done,
    paused: paused ?? this.paused,
    trial: trial,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'task': task,
    'scope': scope,
    'label': label,
    'lang': language,
    'total': total,
    'created': createdAt.toUtc().toIso8601String(),
    'done': done,
    if (paused) 'paused': true,
    if (trial) 'trial': true,
  };

  static AiBatch? fromJson(Object? raw) {
    if (raw is! Map) return null;
    String? s(String k) => raw[k] is String ? raw[k] as String : null;
    final id = s('id'), task = s('task'), scope = s('scope');
    final lang = s('lang'), created = DateTime.tryParse(s('created') ?? '');
    final total = raw['total'];
    if (id == null || task == null || scope == null || lang == null) {
      return null;
    }
    if (created == null || total is! int) return null;
    return AiBatch(
      id: id,
      task: task,
      scope: scope,
      label: s('label') ?? '',
      language: lang,
      total: total,
      createdAt: created,
      done: raw['done'] is int ? raw['done'] as int : 0,
      paused: raw['paused'] == true,
      trial: raw['trial'] == true,
    );
  }
}

/// Where a batch stands, from its record and its jobs still in the queue.
typedef AiBatchCounts = ({
  int total,
  int done,
  int waiting,
  int failed,
  int cancelled,
});

extension AiBatchCountsX on AiBatchCounts {
  /// Nothing of it is left to run.
  bool get finished => waiting == 0;

  /// Clips that ended without a result: failed or let go.
  int get notDone => failed + cancelled;
}
