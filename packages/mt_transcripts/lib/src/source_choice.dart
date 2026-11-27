import 'transcript.dart';

/// **Which of a language's transcripts the reader is shown**: the source
/// the user chose for that clip and language when it is still kept, else
/// what a model wrote when the device prefers it, else the platform's
/// text. One rule for every screen, so the reading room, the phone's
/// sheet, search and the assistant all show the same text.
abstract final class SourceChoice {
  /// The one to show of [sameLanguage], every transcript one clip keeps in
  /// one language; null when there is none.
  static Transcript? pick(
    Iterable<Transcript> sameLanguage, {
    String? chosen,
    bool preferAi = false,
  }) {
    final kept = ordered(sameLanguage);
    if (kept.isEmpty) return null;
    if (chosen != null) {
      for (final t in kept) {
        if (Transcript.sameSource(t.source, chosen)) return t;
      }
    }
    if (preferAi) {
      for (final t in kept) {
        if (t.machineMade) return t;
      }
    }
    return kept.first;
  }

  /// One transcript for each language among [all], each picked as [pick]
  /// does, in the order the languages first appear. [chosenFor] gives the
  /// source chosen for a language.
  static List<Transcript> pickEach(
    Iterable<Transcript> all, {
    String? Function(String language)? chosenFor,
    bool preferAi = false,
  }) {
    final byLanguage = <String, List<Transcript>>{};
    for (final t in all) {
      (byLanguage[t.language] ??= []).add(t);
    }
    return [
      for (final MapEntry(key: language, value: kept) in byLanguage.entries)
        ?pick(kept, chosen: chosenFor?.call(language), preferAi: preferAi),
    ];
  }

  /// [sameLanguage] in the order of [Transcript.sources]: the platform's
  /// text first.
  static List<Transcript> ordered(Iterable<Transcript> sameLanguage) {
    int rank(Transcript t) => Transcript.sources.indexWhere(
      (s) => Transcript.sameSource(s, t.source),
    );
    return [...sameLanguage]..sort((a, b) => rank(a).compareTo(rank(b)));
  }
}
