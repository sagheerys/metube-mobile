import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../ai/card_data.dart';
import '../../ai/privacy_data.dart';
import '../../ai/results_sync.dart';
import '../../library/library_providers.dart';
import '../transcripts_state.dart';

/// Every transcript kept on this phone, without its words, counted again
/// after each change to them.
final transcriptEntriesProvider =
    FutureProvider.autoDispose<List<TranscriptEntry>>((ref) async {
      ref.watch(transcriptsRevisionProvider);
      final store = await ref.watch(transcriptStoreProvider.future);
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
  final store = await ref.read(transcriptStoreProvider.future);
  final gone = await store.removeEntriesEverywhere(
    texts,
    ref.read(transcriptsGoneProvider),
  );
  // Search reads by clip: each clip touched is read again from what it
  // still holds, so another language of it is still found.
  final index = await ref.read(transcriptIndexProvider.future);
  for (final url in {for (final e in texts) e.canonicalUrl}) {
    index.remove(url);
    (await store.readFor(url)).forEach(index.add);
  }
  ref.read(transcriptsRevisionProvider.notifier).state++;
  if ((cards ?? 0) > 0) {
    ref
      ..invalidate(cardUrlsProvider)
      ..invalidate(clipCardProvider);
  }
  return (gone, cards ?? 0);
}
