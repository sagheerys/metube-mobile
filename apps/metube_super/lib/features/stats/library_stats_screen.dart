import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../library/library_providers.dart';
import '../shared/platform_label.dart';
import '../transcripts/transcripts_state.dart';
import 'stats_ai_parts.dart';
import 'stats_data.dart';
import 'stats_lists.dart';
import 'stats_parts.dart';
import 'stats_tags.dart';
import 'stats_usage.dart';

/// The library counted: its items, the transcripts on this phone while
/// they are on, and whether each clip was ever played here.
final libraryStatsProvider = FutureProvider.autoDispose<LibraryStats>((
  ref,
) async {
  final items = await ref.watch(libraryItemsProvider.future);
  final withText = await ref.watch(transcriptsEnabledProvider.future)
      ? await ref.watch(transcriptIndexProvider.future)
      : null;
  final positions = ref.watch(playbackPositionsProvider);
  final played = <String>{
    for (final item in items)
      if (await positions.stampOf(item.canonicalUrl) != null) item.canonicalUrl,
  };
  return statsOf(
    items,
    hasText: (url) => withText?.contains(url) ?? false,
    played: played.contains,
  );
});

/// **Your library**: how many clips, how much room and how many hours, by
/// site, channel and month, what the AI made for them once it is set up,
/// the tags used most, and what may deserve a look. It counts and never
/// deletes: a site, a channel or a tag opens the library filtered to it,
/// a clip its details.
class LibraryStatsScreen extends ConsumerWidget {
  const LibraryStatsScreen({super.key});

  /// How many months show.
  static const _months = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final stats = ref.watch(libraryStatsProvider);
    // **The last figures stay while new ones are counted.** The library
    // refreshes every few seconds, and a page swapped for a spinner each
    // time lost its height and threw the reader back to the top.
    return MTSettingsPage(
      title: l.yourLibrary,
      child: switch (stats.valueOrNull) {
        final value? when value.count > 0 => _page(context, ref, value),
        _? => MTEmptyState(title: l.noVideosFound, message: l.desktopStatsHint),
        null when stats.hasError => MTEmptyState(
          title: l.serverStatusOffline,
          message: l.desktopStatsHint,
          actionLabel: l.retry,
          onAction: () => ref.invalidate(libraryStatsProvider),
        ),
        null => const Padding(
          padding: EdgeInsets.all(MTSpace.xl),
          child: Center(child: MTSpinner()),
        ),
      },
    );
  }

  Widget _page(BuildContext context, WidgetRef ref, LibraryStats value) {
    final ai = ref.watch(statsAiProvider);
    // Counted only once a provider is set up and AI is on: the figures
    // belong to a feature in use, never to one the user did not ask for.
    final made = ai == StatsAi.on
        ? ref.watch(libraryAiStatsProvider).valueOrNull
        : null;
    final tags = ref.watch(statsTopTagsProvider);
    final unfinished =
        ref.watch(statsUnfinishedProvider).valueOrNull ?? const [];
    final tablet = MTAdaptiveScaffold.hasRail(context);
    final content = [
      _bySite(context, ref, value),
      if (value.byChannel.isNotEmpty) _byChannel(context, ref, value),
      if (value.byMonth.length > 1) _byMonth(context, value),
    ];
    final aside = [
      if (made != null) ...[
        StatsAiCard(stats: made),
        const StatsUsageCard(),
      ] else if (ai == StatsAi.notSetUp || ai == StatsAi.off)
        StatsAiNote(off: ai == StatsAi.off),
      if (tags.isNotEmpty)
        StatsTopTags(
          tags: tags,
          onOpen: (tag) =>
              _openLibrary(context, ref, (view) => view.setTag(tag)),
        ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        // Two columns only where each still has a phone's width: the
        // settings list beside this page leaves a small tablet too little.
        final columns = tablet && box.maxWidth >= MTBreakpoint.medium;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _figures(context, value, made, inRow: tablet),
            if (columns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _column(content)),
                  const SizedBox(width: MTSpace.lg),
                  Expanded(child: _column(aside)),
                ],
              )
            else ...[
              ...aside,
              ...content,
            ],
            StatsWorthALook(stats: value, unfinished: unfinished),
          ],
        );
      },
    );
  }

  static Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );

  Widget _figures(
    BuildContext context,
    LibraryStats s,
    LibraryAiStats? made, {
    required bool inRow,
  }) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final figures = [
      (value: '${s.count}', label: l.desktopStatsClips),
      (value: mtFormatSize(s.bytes), label: l.desktopStatsRoom),
      // Only when most lengths are known: a total of the few known
      // would read as the whole library's.
      if (s.timed * 2 >= s.count)
        (
          value: l.desktopStatsHours(s.length.inHours),
          label: l.desktopStatsLength,
        ),
      if (made != null)
        (
          value: l.statsOfTotal(made.summarised, made.clips),
          label: l.statsSummarized,
        ),
    ];
    // Four side by side leave a phone's figures too narrow to read, so
    // there they sit two by two; three stay in the one row they had.
    final grid = figures.length == 4 && !inRow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatsCard(
          title: null,
          child: grid
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StatsFigures(figures: figures.sublist(0, 2)),
                    Divider(
                      height: MTSpace.lg,
                      thickness: MTThemeX.of(context).hairline,
                      color: p.line,
                    ),
                    StatsFigures(figures: figures.sublist(2)),
                  ],
                )
              : StatsFigures(figures: figures),
        ),
        const SizedBox(height: MTSpace.xs),
        Text(
          l.desktopStatsHint,
          style: Theme.of(context).textTheme.labelSmall!
              .copyWith(color: p.ink3),
        ),
      ],
    );
  }

  Widget _bySite(BuildContext context, WidgetRef ref, LibraryStats s) {
    final l = context.mtl;
    // By room taken; by count when no size is known at all.
    final sized = s.bySite.any((r) => r.bytes > 0);
    return StatsCard(
      title: l.desktopStatsBySite,
      child: StatsBars(
        rows: [
          for (final r in s.bySite)
            (
              label: platformLabel(l, r.key),
              measure: sized ? r.bytes : r.count,
              value: statsCountAndSize(l, r.count, r.bytes),
              onTap: () =>
                  _openLibrary(context, ref, (view) => view.setPlatform(r.key)),
            ),
        ],
      ),
    );
  }

  Widget _byChannel(BuildContext context, WidgetRef ref, LibraryStats s) {
    final l = context.mtl;
    return StatsCard(
      title: l.desktopStatsByChannel,
      child: StatsBars(
        rows: [
          for (final r in s.byChannel)
            (
              label: r.key,
              measure: r.count,
              value: statsCountAndSize(l, r.count, r.bytes),
              onTap: () => _openLibrary(context, ref, (view) {
                if (ref.read(libraryViewProvider).channel != r.key) {
                  view.toggleChannel(r.key);
                }
              }),
            ),
          if (s.otherChannels case final rest?)
            (
              label: l.desktopStatsOtherChannels,
              measure: rest.count,
              value: statsCountAndSize(l, rest.count, rest.bytes),
              onTap: null,
            ),
        ],
      ),
    );
  }

  Widget _byMonth(BuildContext context, LibraryStats s) {
    final dates = MaterialLocalizations.of(context);
    return StatsCard(
      title: context.mtl.desktopStatsByMonth,
      child: StatsMonths(
        months: [
          for (final r in s.byMonth.take(_months).toList().reversed)
            // The month's name alone: the year is the same for most.
            (
              label: dates.formatMonthYear(r.key).split(' ').first,
              count: r.count,
            ),
        ],
      ),
    );
  }

  /// The library tab, filtered as [filter] sets it.
  void _openLibrary(
    BuildContext context,
    WidgetRef ref,
    void Function(LibraryViewNotifier view) filter,
  ) {
    filter(ref.read(libraryViewProvider.notifier));
    context.go('/');
  }
}
