import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show PlaybackPositionStore;
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../ai/auto_tags_data.dart';
import '../ai/card_data.dart';
import '../ai/privacy_data.dart';
import '../ai/provider_data.dart';
import '../library/library_providers.dart';
import '../screen/screen_data.dart';
import '../transcripts/transcripts_state.dart';

/// How the page speaks of AI: its figures once a provider is set up, a
/// quiet offer without one, and a plain "stopped" when the switch says so.
/// AI stays an extra the page can do without, never a gap in it.
enum StatsAi { notSetUp, off, on }

/// Null while the provider's settings are still being read, so a page
/// with a provider never flashes the offer to add one.
final statsAiProvider = Provider<StatsAi?>((ref) {
  if (ref.watch(aiOffProvider)) return StatsAi.off;
  final state = ref.watch(aiProviderStateProvider);
  if (!state.hasValue) return null;
  return state.requireValue.settings == null ? StatsAi.notSetUp : StatsAi.on;
});

/// What the AI made for the library on this phone, clip by clip.
final class LibraryAiStats {
  const LibraryAiStats({
    required this.clips,
    required this.summarised,
    required this.translated,
    required this.languages,
    required this.tagged,
    required this.screen,
  });

  final int clips;
  final int summarised;
  final int translated;

  /// The clips translated into each language, the most first.
  final List<({String language, int clips})> languages;
  final int tagged;
  final int screen;
}

/// Counts [items] against what was made for them. Only clips still in the
/// library count, so a result left behind by a deleted clip never makes
/// the share pass the whole.
LibraryAiStats aiStatsOf(
  List<LibraryItem> items, {
  required Set<String> cards,
  required List<String> Function(String canonicalUrl) translations,
  required bool Function(String canonicalUrl) tagged,
  required bool Function(String canonicalUrl) screen,
}) {
  var summarised = 0, translated = 0, taggedCount = 0, screenCount = 0;
  final languages = <String, int>{};
  for (final item in items) {
    final url = item.canonicalUrl;
    if (cards.contains(url)) summarised++;
    final into = translations(url).toSet();
    if (into.isNotEmpty) translated++;
    for (final language in into) {
      languages[language] = (languages[language] ?? 0) + 1;
    }
    if (tagged(url)) taggedCount++;
    if (screen(url)) screenCount++;
  }
  return LibraryAiStats(
    clips: items.length,
    summarised: summarised,
    translated: translated,
    languages: [
      for (final MapEntry(:key, :value) in languages.entries)
        (language: key, clips: value),
    ]..sort((a, b) => b.clips.compareTo(a.clips)),
    tagged: taggedCount,
    screen: screenCount,
  );
}

final libraryAiStatsProvider = FutureProvider.autoDispose<LibraryAiStats>((
  ref,
) async {
  final items = await ref.watch(libraryItemsProvider.future);
  final cards = await ref.watch(cardUrlsProvider.future);
  ref.watch(transcriptsRevisionProvider);
  final index = await ref.watch(transcriptIndexProvider.future);
  final tags = await ref.watch(autoTagViewProvider.future);
  final screen = await ref.watch(statsScreenNamesProvider.future);
  return aiStatsOf(
    items,
    cards: cards,
    translations: (url) => [
      for (final t in index.transcriptsFor(url))
        if (Transcript.translated(t.source))
          Transcript.baseLanguage(t.language),
    ],
    tagged: (url) => tags.of(url).isNotEmpty,
    screen: (url) => screen.contains(TranscriptStore.nameFor(url, 'screen')),
  );
});

/// The names of the screen readings kept here. Matched by file name, as
/// the store names them, rather than opened one by one: a library of a
/// thousand clips would otherwise be read whole at every refresh.
final statsScreenNamesProvider = FutureProvider.autoDispose<Set<String>>((
  ref,
) async {
  final root = ref.watch(screenStoreProvider)?.root;
  if (root == null || !await root.exists()) return const {};
  return {
    await for (final e in root.list())
      if (e is File && e.path.endsWith('.json'))
        e.path.substring(e.path.lastIndexOf(Platform.pathSeparator) + 1),
  };
});

/// A clip begun and left before its end, and where.
typedef StatsUnfinished = ({LibraryItem item, Duration at});

/// The clips with a resume point, the one stopped most recently first. A
/// point near the end is cleared as it is saved, so what is left was not
/// played to the end.
final statsUnfinishedProvider =
    FutureProvider.autoDispose<List<StatsUnfinished>>((ref) async {
      final items = await ref.watch(libraryItemsProvider.future);
      final positions = ref.watch(playbackPositionsProvider);
      final found = <(StatsUnfinished, DateTime?)>[];
      for (final item in items) {
        final url = item.canonicalUrl;
        final at = await positions.positionOf(url);
        if (at == null) continue;
        // A point saved before the length was known may sit at the end.
        if (item.duration case final d?
            when at >= d - PlaybackPositionStore.endThreshold) {
          continue;
        }
        found.add(((item: item, at: at), await positions.stampOf(url)));
      }
      found.sort(
        (a, b) => switch ((a.$2, b.$2)) {
          (null, null) => 0,
          (null, _) => 1,
          (_, null) => -1,
          (final x?, final y?) => y.compareTo(x),
        },
      );
      return [for (final (entry, _) in found) entry];
    });

/// A tag and the clips that carry it; [auto] when only the AI gave it.
typedef StatsTag = ({String name, int count, bool auto});

/// The [top] tags with most clips, the user's and the AI's by name, as
/// the library's filter gathers them: a clip with both counts once.
List<StatsTag> topTagsOf(
  List<LibraryItem> items,
  Map<String, List<String>> autos, {
  int top = 5,
}) {
  final own = <String, int>{};
  final ai = <String, int>{};
  for (final item in items) {
    final mine = {
      for (final t in item.tags)
        if (t != MTConstants.favoritesSystemTag) t,
    };
    for (final t in mine) {
      own[t] = (own[t] ?? 0) + 1;
    }
    for (final t in {...?autos[item.canonicalUrl]}) {
      if (!mine.contains(t)) ai[t] = (ai[t] ?? 0) + 1;
    }
  }
  final tags = [
    for (final name in {...own.keys, ...ai.keys})
      (
        name: name,
        count: (own[name] ?? 0) + (ai[name] ?? 0),
        auto: !own.containsKey(name),
      ),
  ];
  tags.sort(
    (a, b) => b.count != a.count
        ? b.count.compareTo(a.count)
        : a.name.compareTo(b.name),
  );
  return tags.take(top).toList();
}

final statsTopTagsProvider = Provider.autoDispose<List<StatsTag>>(
  (ref) => topTagsOf(
    ref.watch(libraryItemsProvider).valueOrNull ?? const [],
    ref.watch(autoTagNamesByClipProvider),
  ),
);

/// A share of the month's tokens: a task's, or the rest gathered ([task]
/// null) once there are more than the bar can tell apart.
typedef StatsUse = ({String? task, int tokens});

/// The month's tokens by task, the largest first; past [most] parts the
/// smallest are summed into one, as the accent has only so many shades.
List<StatsUse> usageOf(AiMonth month, {int most = 4}) {
  final parts = [
    for (final MapEntry(:key, :value) in month.byTask.entries)
      if (value.tokens > 0) (task: key, tokens: value.tokens),
  ]..sort((a, b) => b.tokens.compareTo(a.tokens));
  if (parts.length <= most) return parts;
  final rest = parts.skip(most - 1).fold(0, (sum, p) => sum + p.tokens);
  return [...parts.take(most - 1), (task: null, tokens: rest)];
}
