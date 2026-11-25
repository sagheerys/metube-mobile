import 'package:mt_core/mt_core.dart';

import 'transcript.dart';
import 'transcript_census.dart';
import 'transcript_store.dart';

/// Deleting transcripts on every synced device, not this one alone: each
/// is marked in [TranscriptsGone] before it goes, so the next sync takes
/// the other devices' copies away and none is handed back. Marked first:
/// a deletion cut short leaves the mark, and the sync finishes it.
extension TranscriptsEverywhere on TranscriptStore {
  /// Removes every transcript of [canonicalUrls] and returns them, for the
  /// search index.
  Future<List<Transcript>> removeEverywhere(
    Set<String> canonicalUrls,
    TranscriptsGone gone,
  ) async {
    if (canonicalUrls.isEmpty) return const [];
    final removed = [
      await for (final t in readAll())
        if (canonicalUrls.contains(t.canonicalUrl)) t,
    ];
    await gone.mark([for (final t in removed) _nameOf(t)]);
    await removeWhere((t) => canonicalUrls.contains(t.canonicalUrl));
    return removed;
  }

  /// The transcripts the user picked on the "manage transcripts" page,
  /// each one alone: another language or source of the same clip stays.
  /// Returns how many went.
  Future<int> removeEntriesEverywhere(
    Iterable<TranscriptEntry> entries,
    TranscriptsGone gone,
  ) async {
    final picked = {for (final e in entries) (e.canonicalUrl, e.language)};
    if (picked.isEmpty) return 0;
    await gone.mark([
      for (final (url, language) in picked)
        TranscriptStore.nameFor(url, language),
    ]);
    return removeWhere((t) => picked.contains((t.canonicalUrl, t.language)));
  }

  /// "Delete every transcript", on every device: returns how many went.
  Future<int> clearEverywhere(TranscriptsGone gone) async {
    final names = [await for (final t in readAll()) _nameOf(t)];
    await gone.mark(names);
    await clear();
    return names.length;
  }

  /// [transcripts] brought back on the user's word (a file they exported,
  /// imported): each beats its deletion, or the next sync would take it
  /// away again.
  static Future<void> takeBack(
    Iterable<Transcript> transcripts,
    TranscriptsGone gone,
  ) async {
    for (final t in transcripts) {
      await gone.clear(_nameOf(t));
    }
  }

  /// The languages among [languages] the user deleted from
  /// [canonicalUrl]: the clip offers "fetch it again" for them, since
  /// nothing fetches them on its own.
  static List<String> goneLanguages(
    Map<String, int> since,
    String canonicalUrl,
    Iterable<String> languages,
  ) => [
    for (final language in languages)
      if (since.containsKey(TranscriptStore.nameFor(canonicalUrl, language)))
        language,
  ];

  /// "Fetch it again" for [canonicalUrl] in [languages]: the deletions are
  /// lifted first, so the fetch that follows keeps what it finds and the
  /// other devices take it again.
  static Future<void> allowAgain(
    String canonicalUrl,
    Iterable<String> languages,
    TranscriptsGone gone,
  ) async {
    for (final language in languages) {
      await gone.clear(TranscriptStore.nameFor(canonicalUrl, language));
    }
  }

  static String _nameOf(Transcript t) =>
      TranscriptStore.nameFor(t.canonicalUrl, t.language);
}
