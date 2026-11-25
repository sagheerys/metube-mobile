import 'package:mt_transcripts/mt_transcripts.dart';

import '../card/clip_card.dart';
import 'artifact_store.dart';

/// The summaries made from transcripts the user is deleting. A summary
/// says which text it was made from; once that text is gone it would name
/// a transcript no longer there, so it goes with it, and the confirmation
/// says how many.
extension CardsOnText on ArtifactStore {
  /// The cards made from [entries]: the same clip, language and source.
  /// One made from the screen alone, or written by an assistant, rests on
  /// no transcript and is never among them.
  Future<List<Artifact>> cardsOn(Iterable<TranscriptEntry> entries) async {
    final texts = {
      for (final e in entries) (e.canonicalUrl, e.language, e.source),
    };
    if (texts.isEmpty) return const [];
    return [
      await for (final a in readAll(kind: ClipCard.kind))
        if (ClipCard.fromJson(a.data)?.basis case final basis?
            when basis.spoken &&
                texts.contains((
                  a.id.canonicalUrl,
                  basis.language,
                  basis.source,
                )))
          a,
    ];
  }

  /// Removes the cards made from [entries]; returns how many went.
  Future<int> removeCardsOn(Iterable<TranscriptEntry> entries) async {
    final ids = {for (final a in await cardsOn(entries)) a.id};
    if (ids.isEmpty) return 0;
    return removeWhere((a) => ids.contains(a.id));
  }
}
