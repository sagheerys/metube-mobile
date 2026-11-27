import 'transcript.dart';
import 'transcript_store.dart';

/// One kept transcript as the "manage transcripts" page lists it: who made
/// it and the room it takes, without its words. Hundreds are held at once,
/// and their text is tens of megabytes the page never shows.
final class TranscriptEntry {
  const TranscriptEntry({
    required this.canonicalUrl,
    required this.language,
    required this.source,
    required this.fetchedAt,
    required this.bytes,
    this.model,
    this.from,
  });

  TranscriptEntry.of(Transcript t, this.bytes)
    : canonicalUrl = t.canonicalUrl,
      language = t.language,
      source = t.source,
      fetchedAt = t.fetchedAt,
      model = t.model,
      from = t.from;

  final String canonicalUrl;
  final String language;
  final String source;
  final DateTime fetchedAt;
  final int bytes;
  final String? model;
  final String? from;

  /// A model wrote it: what "delete every machine-made transcript" takes,
  /// and the platform's text it never touches.
  bool get machineMade =>
      source == Transcript.speech || source == Transcript.translation;

  /// The row it is counted under: every source a model did not write is
  /// the platform's, whatever older code named it.
  String get group => machineMade ? source : Transcript.captions;

  /// Its file's name, which is also its name in the deletions synced.
  String get name =>
      TranscriptStore.nameFor(canonicalUrl, language, source: source);
}

/// A row of the page's table, or what the user picked from it: a source,
/// and one of its models or all of them.
final class TranscriptPick {
  const TranscriptPick(this.group, {this.model, this.anyModel = true});

  /// One model of [group]; [model] null is the transcripts that name none.
  const TranscriptPick.model(this.group, this.model) : anyModel = false;

  final String group;
  final String? model;
  final bool anyModel;

  bool matches(TranscriptEntry e) =>
      e.group == group && (anyModel || e.model == model);

  @override
  bool operator ==(Object other) =>
      other is TranscriptPick &&
      other.group == group &&
      other.model == model &&
      other.anyModel == anyModel;

  @override
  int get hashCode => Object.hash(group, model, anyModel);
}

/// How many transcripts a row holds, for how many clips, and their size.
final class CensusRow {
  const CensusRow({
    required this.pick,
    required this.count,
    required this.clips,
    required this.bytes,
    this.models = const [],
  });

  final TranscriptPick pick;
  final int count;
  final int clips;
  final int bytes;

  /// A source's models, each a row under it; empty when it has one or none
  /// worth telling apart.
  final List<CensusRow> models;

  static CensusRow of(TranscriptPick pick, List<TranscriptEntry> entries) =>
      CensusRow(
        pick: pick,
        count: entries.length,
        clips: {for (final e in entries) e.canonicalUrl}.length,
        bytes: entries.fold(0, (sum, e) => sum + e.bytes),
      );
}

/// **The page's table**: every source with its count and size, the models
/// under a machine source, and the languages to narrow it by.
final class TranscriptCensus {
  TranscriptCensus._(this.all, this.shown, this.language);

  /// [language] narrows every count but the languages' own.
  factory TranscriptCensus.of(
    List<TranscriptEntry> entries, {
    String? language,
  }) => TranscriptCensus._(entries, [
    for (final e in entries)
      if (language == null || e.language == language) e,
  ], language);

  /// Every kept transcript, whatever the language picked.
  final List<TranscriptEntry> all;

  /// Those of the language picked, or all of them.
  final List<TranscriptEntry> shown;
  final String? language;

  /// The platform's first, then what a model heard, then what it
  /// translated: the order of trust, and of the size they usually take.
  static const order = [
    Transcript.captions,
    Transcript.speech,
    Transcript.translation,
  ];

  int get count => shown.length;
  int get clips => {for (final e in shown) e.canonicalUrl}.length;
  int get bytes => shown.fold(0, (sum, e) => sum + e.bytes);

  /// The sources that hold something in the language picked.
  List<CensusRow> get rows => [
    for (final group in order)
      if (_of(TranscriptPick(group)) case final list when list.isNotEmpty)
        _row(group, list),
  ];

  CensusRow _row(String group, List<TranscriptEntry> list) {
    final models = {for (final e in list) e.model};
    final row = CensusRow.of(TranscriptPick(group), list);
    if (group == Transcript.captions || models.length < 2) return row;
    return CensusRow(
      pick: row.pick,
      count: row.count,
      clips: row.clips,
      bytes: row.bytes,
      models: [
        for (final m in _byCount(models, list))
          CensusRow.of(
            TranscriptPick.model(group, m),
            _of(TranscriptPick.model(group, m)),
          ),
      ],
    );
  }

  /// The one model a machine source's transcripts all name, said beside
  /// its row; null when there are several, or none named.
  String? onlyModelOf(CensusRow row) {
    if (row.pick.group == Transcript.captions || row.models.isNotEmpty) {
      return null;
    }
    return _of(row.pick).firstOrNull?.model;
  }

  static List<String?> _byCount(Set<String?> models, List<TranscriptEntry> l) {
    int n(String? m) => l.where((e) => e.model == m).length;
    return models.toList()..sort((a, b) => n(b).compareTo(n(a)));
  }

  /// Every language kept, the most first, with its count.
  List<(String, int)> get languages {
    final counts = <String, int>{};
    for (final e in all) {
      counts[e.language] = (counts[e.language] ?? 0) + 1;
    }
    return [for (final MapEntry(:key, :value) in counts.entries) (key, value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));
  }

  /// The transcripts of [pick] in the language picked, the newest first.
  List<TranscriptEntry> of(TranscriptPick pick) =>
      _of(pick)..sort((a, b) => b.fetchedAt.compareTo(a.fetchedAt));

  List<TranscriptEntry> _of(TranscriptPick pick) => [
    for (final e in shown)
      if (pick.matches(e)) e,
  ];

  /// Every machine-made one, in every language: the page's last line.
  List<TranscriptEntry> get machineMade => [
    for (final e in all)
      if (e.machineMade) e,
  ];

  /// A translation whose source text is no longer kept: it stays, marked,
  /// until the user deletes it too.
  bool orphan(TranscriptEntry e) =>
      e.source == Transcript.translation &&
      e.from != null &&
      !all.any((o) => o.canonicalUrl == e.canonicalUrl && o.language == e.from);

  /// The translations made from [gone] that are not going with them: they
  /// stay and will read as orphans.
  List<TranscriptEntry> derivedFrom(List<TranscriptEntry> gone) {
    final names = {for (final e in gone) e.name};
    final from = {for (final e in gone) (e.canonicalUrl, e.language)};
    return [
      for (final e in all)
        if (e.source == Transcript.translation &&
            !names.contains(e.name) &&
            from.contains((e.canonicalUrl, e.from)))
          e,
    ];
  }
}
