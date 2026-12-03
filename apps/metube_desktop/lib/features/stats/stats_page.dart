import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/library_data.dart';
import '../../data/transcripts_data.dart';
import '../../di.dart';
import '../../shell/shell_metrics.dart';
import 'stats_ai.dart';
import 'stats_ai_data.dart';
import 'stats_bars.dart';
import 'stats_content.dart';
import 'stats_tags.dart';
import 'stats_usage.dart';

/// The library counted: from its items, the transcripts on this computer
/// and whether each clip was ever played here.
final libraryStatsProvider = FutureProvider<LibraryStats>((ref) async {
  final items = await ref.watch(libraryItemsProvider.future);
  final index = await ref.watch(transcriptIndexProvider.future);
  final positions = PlaybackPositionStore(
    store: ref.watch(keyValueStoreProvider),
    mutex: ref.watch(prefsMutexProvider),
  );
  final played = <String>{
    for (final item in items)
      if (await positions.stampOf(item.canonicalUrl) != null) item.canonicalUrl,
  };
  return statsOf(items, hasText: index.contains, played: played.contains);
});

/// **Library statistics**: how many clips, how much room and how many
/// hours, by site, channel and month, what AI made for them when it is set
/// up, and what may deserve a look. It suggests and never deletes: a clip
/// opens its page, where the user decides.
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  /// Wide enough for the content and the second column side by side,
  /// each still holding a bar between its name and its figures.
  static const double _twoColumns = 820;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final stats = ref.watch(libraryStatsProvider);
    final unfinished =
        ref.watch(statsUnfinishedProvider).valueOrNull ?? const [];
    // **The last figures stay while new ones are counted.** The library
    // refreshes every few seconds, and a page swapped for a spinner each
    // time lost its scroll position.
    return switch (stats.valueOrNull) {
      final value? when value.count > 0 => LayoutBuilder(
        builder: (context, box) {
          final content = statsContent(context, value);
          // AI first, then the month's use, then the tags: below the
          // figures on a narrow window, beside the content on a wide one.
          final side = [
            StatsAiSection(count: value.count),
            if (ref.watch(statsAiProvider) == StatsAi.on) const StatsUsage(),
            const StatsTopTags(),
          ];
          return SingleChildScrollView(
            padding: const EdgeInsets.all(MTSpace.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Heading(stats: value),
                const SizedBox(height: MTSpace.xl),
                if (box.maxWidth >= _twoColumns &&
                    // Below this the side panel opens over the page, where
                    // it would hide a second column whole.
                    MediaQuery.sizeOf(context).width >=
                        EmberShellSize.panelBeside)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Column(children: content)),
                      const SizedBox(width: MTSpace.xxl),
                      Expanded(child: Column(children: side)),
                    ],
                  )
                else
                  Column(children: [...side, ...content]),
                StatsWorthALook(stats: value, unfinished: unfinished),
              ],
            ),
          );
        },
      ),
      _? => Center(
        child: MTEmptyFrame(
          title: l.noVideosFound,
          message: l.desktopEmptyLibraryMessage,
        ),
      ),
      null when stats.hasError => Center(
        child: MTEmptyFrame(
          title: l.serverStatusOffline,
          message: l.desktopServerPartMissing,
          actionLabel: l.retry,
          onAction: () => ref.invalidate(libraryStatsProvider),
        ),
      ),
      null => const Center(child: MTSpinner()),
    };
  }
}

/// Arabic-Indic digits as the rest of the app writes digits.
String westernDigits(String text) => mtWesternDigits(text);

/// The title, what the page is for, and the library in five figures; a
/// sixth, how many have a summary, while AI is set up and on.
class _Heading extends ConsumerWidget {
  const _Heading({required this.stats});

  final LibraryStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final summarized = ref.watch(statsAiProvider) == StatsAi.on
        ? ref.watch(statsAiCountsProvider).valueOrNull?.summarized
        : null;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final share = (stats.withText * 100 / stats.count).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.desktopStats, style: text.headlineSmall),
        const SizedBox(height: MTSpace.xxs),
        Text(
          l.desktopStatsHint,
          style: text.bodySmall?.copyWith(color: p.ink3),
        ),
        const SizedBox(height: MTSpace.lg),
        StatsFigures(
          figures: [
            StatsTile(value: '${stats.count}', label: l.desktopStatsClips),
            StatsTile(
              value: mtFormatSize(stats.bytes),
              label: l.desktopStatsRoom,
            ),
            // Only when most lengths are known: a total of the few known
            // would read as the library's.
            if (stats.timed * 2 >= stats.count)
              StatsTile(
                value: l.desktopStatsHours(stats.length.inHours),
                label: l.desktopStatsLength,
              ),
            StatsTile(
              value: mtLtrRun('$share%'),
              label: l.desktopStatsWithText,
            ),
            StatsTile(
              value: '${stats.neverPlayed.length}',
              label: l.desktopStatsNeverPlayed,
            ),
            if (summarized != null)
              StatsTile(
                value: l.batchProgress(summarized, stats.count),
                label: l.desktopStatsSummarized,
              ),
          ],
        ),
      ],
    );
  }
}
