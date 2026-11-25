import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../../data/ai/card_data.dart';
import '../../../data/ai/privacy_data.dart';
import '../../../data/ai/results_sync.dart';
import '../../../data/library_data.dart';
import '../../../data/transcripts_data.dart';
import '../transcripts_pane.dart';

/// Every transcript kept here, without its words, read again each time the
/// page opens: transcripts arrive and go while it is closed.
final transcriptEntriesProvider =
    FutureProvider.autoDispose<List<TranscriptEntry>>((ref) async {
      final store = ref.watch(transcriptStoreProvider);
      if (store == null) return const [];
      return store.entries().toList();
    });

/// Each clip's title, to name a transcript by the clip it belongs to.
final clipTitlesProvider = FutureProvider.autoDispose<Map<String, String>>((
  ref,
) async {
  final items = await ref.watch(libraryItemsProvider.future);
  return {for (final i in items) i.canonicalUrl: i.title};
});

/// What deleting [texts] takes with it and what it leaves, told before
/// the user confirms.
typedef ManageDeletion = ({
  List<TranscriptEntry> texts,
  int cards,
  int derived,
});

Future<ManageDeletion> planDeletion(
  WidgetRef ref,
  TranscriptCensus census,
  List<TranscriptEntry> texts,
) async {
  final cards = await ref.read(aiArtifactStoreProvider)?.cardsOn(texts);
  return (
    texts: texts,
    cards: cards?.length ?? 0,
    derived: census.derivedFrom(texts).length,
  );
}

/// Deletes [texts] on every synced device, with the summaries made from
/// them. Returns how many of each went.
Future<(int, int)> deleteTexts(
  WidgetRef ref,
  List<TranscriptEntry> texts,
) async {
  final results = ref.read(aiArtifactStoreProvider);
  // Marked first, so the other devices drop their copies of them too.
  await forgetResults(ref.read, [
    for (final a in await results?.cardsOn(texts) ?? const <Artifact>[]) a.id,
  ]);
  final cards = await results?.removeCardsOn(texts);
  final gone = await ref
      .read(transcriptStoreProvider)
      ?.removeEntriesEverywhere(texts, ref.read(transcriptsGoneProvider));
  ref
    ..invalidate(transcriptEntriesProvider)
    ..invalidate(transcriptIndexProvider)
    ..invalidate(transcriptForProvider)
    ..invalidate(transcriptsSummaryProvider);
  if ((cards ?? 0) > 0) {
    ref
      ..invalidate(cardUrlsProvider)
      ..invalidate(clipCardProvider)
      ..invalidate(searchedCardsProvider);
  }
  return (gone ?? 0, cards ?? 0);
}
