import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../data/ai/auto_tags_data.dart';
import '../../data/ai/batch_jobs.dart';
import '../../data/ai/batch_plan.dart';
import '../../data/ai/card_data.dart';
import '../../data/ai/privacy_data.dart';
import '../../data/ai/provider_data.dart';
import '../../data/library_data.dart';
import '../../data/screen/screen_data.dart';
import '../../data/transcripts_data.dart';
import '../../di.dart';

/// Where the page asks its batches from: the whole library, so their
/// progress line shows under the library's heading.
const BatchWhere statsWhere = (scope: 'library', label: '');

/// What the page says of AI: nothing set up, set up but stopped by its
/// switch, or at work.
enum StatsAi { none, off, on }

/// **AI reads as optional here**: without a provider the page offers it
/// once, quietly, and with "stop all AI" on it says so and offers nothing.
/// The switch is read first, so a stopped app never offers a key.
final statsAiProvider = Provider<StatsAi>((ref) {
  if (ref.watch(aiOffProvider)) return StatsAi.off;
  final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  return settings == null ? StatsAi.none : StatsAi.on;
});

/// What AI made for the library's clips: summaries in the reader's
/// language, machine translations by language, the AI's tags, and screen
/// text.
final class StatsAiCounts {
  const StatsAiCounts({
    required this.summarized,
    required this.translated,
    required this.byLanguage,
    required this.tagged,
    required this.screen,
  });

  final int summarized;
  final int translated;

  /// Clips with a translation into each language, most first.
  final List<MapEntry<String, int>> byLanguage;
  final int tagged;
  final int screen;
}

/// The page's own counts are let go when it closes: the library is read
/// again every few seconds, and nobody reads a page that is not open.
final statsAiCountsProvider = FutureProvider.autoDispose<StatsAiCounts>((
  ref,
) async {
  final items = await ref.watch(libraryItemsProvider.future);
  final cards = await ref.watch(cardUrlsProvider.future);
  final index = await ref.watch(transcriptIndexProvider.future);
  final tags = await ref.watch(autoTagViewProvider.future);
  final screenNames = await _screenNames(ref.watch(screenStoreProvider));
  var summarized = 0, translated = 0, tagged = 0, screen = 0;
  final languages = <String, int>{};
  for (final item in items) {
    final url = item.canonicalUrl;
    if (cards.contains(url)) summarized++;
    if (tags.of(url).isNotEmpty) tagged++;
    if (screenNames.contains(TranscriptStore.nameFor(url, 'screen'))) {
      screen++;
    }
    // One clip counts once per language, whoever translated it.
    final into = {
      for (final t in index.transcriptsFor(url))
        if (Transcript.translated(t.source))
          Transcript.baseLanguage(t.language),
    };
    if (into.isNotEmpty) translated++;
    for (final language in into) {
      languages[language] = (languages[language] ?? 0) + 1;
    }
  }
  return StatsAiCounts(
    summarized: summarized,
    translated: translated,
    byLanguage: languages.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)),
    tagged: tagged,
    screen: screen,
  );
});

/// The file names of the screen readings kept on this computer. A reading
/// is counted only for a clip in this library: the folder also holds those
/// of clips deleted since, or of another server's library, and counting
/// the folder said "14 clips" of a library that had none.
Future<Set<String>> _screenNames(ScreenTextStore? store) async {
  final root = store?.root;
  if (root == null || !await root.exists()) return const {};
  return {
    await for (final e in root.list())
      if (e is File && e.path.endsWith('.json')) e.uri.pathSegments.last,
  };
}

/// About what summarising the clips without a summary would take, from the
/// batch's own plan. Planned again only when the library's size or its
/// summaries change: the plan reads every kept text, and the library is
/// read again every few seconds.
final statsSummaryCostProvider = FutureProvider.autoDispose<int?>((ref) async {
  if (ref.watch(cardProviderProvider) == null) return null;
  await ref.watch(libraryItemsProvider.selectAsync((items) => items.length));
  await ref.watch(cardUrlsProvider.future);
  final items = await ref.read(libraryItemsProvider.future);
  final plan = await ref
      .read(batchJobsProvider.notifier)
      .plan(BatchTask.summary, items, where: statsWhere);
  return plan?.tokens;
});

/// A clip left partway, and where.
typedef StatsUnfinished = ({LibraryItem item, Duration at});

/// **Clips with a resume point**: the player keeps one until a clip is
/// played to its end, so every clip with one was left partway. The latest
/// played first, by the stamp the player writes beside it.
final statsUnfinishedProvider =
    FutureProvider.autoDispose<List<StatsUnfinished>>((ref) async {
      final items = await ref.watch(libraryItemsProvider.future);
      final positions = PlaybackPositionStore(
        store: ref.watch(keyValueStoreProvider),
        mutex: ref.watch(prefsMutexProvider),
      );
      final found = <(int, StatsUnfinished)>[];
      for (final item in items) {
        final at = await positions.positionOf(item.canonicalUrl);
        if (at == null) continue;
        final stamp = await positions.stampOf(item.canonicalUrl);
        found.add((stamp?.millisecondsSinceEpoch ?? 0, (item: item, at: at)));
      }
      found.sort((a, b) => b.$1.compareTo(a.$1));
      return [for (final (_, clip) in found) clip];
    });

/// A tag, how many clips carry it, and whether only the AI gave it.
typedef StatsTag = ({String name, int count, bool auto});

/// How many tags the page names.
const statsTopTags = 5;

/// **The tags on most clips**, the user's and the AI's together by name,
/// as the library's filter gathers them. A tag the user never set is the
/// AI's alone and is drawn as one.
final statsTagsProvider = Provider<List<StatsTag>>((ref) {
  final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
  final autos = ref.watch(autoTagNamesByClipProvider);
  final own = <String>{};
  final counts = <String, int>{};
  for (final item in items) {
    final mine = [
      for (final t in item.tags)
        if (t != MTConstants.favoritesSystemTag) t,
    ];
    own.addAll(mine);
    for (final name in {...mine, ...?autos[item.canonicalUrl]}) {
      counts[name] = (counts[name] ?? 0) + 1;
    }
  }
  final ranked = counts.entries.toList()
    ..sort(
      (a, b) => b.value != a.value
          ? b.value.compareTo(a.value)
          : a.key.compareTo(b.key),
    );
  return [
    for (final e in ranked.take(statsTopTags))
      (name: e.key, count: e.value, auto: !own.contains(e.key)),
  ];
});
