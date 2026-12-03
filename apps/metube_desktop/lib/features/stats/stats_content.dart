import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_ui/mt_ui.dart';

import '../../router.dart';
import '../library/platform_label.dart';
import 'stats_ai_data.dart';
import 'stats_bars.dart';
import 'stats_parts.dart';

/// What the library holds, by site, by channel and by month added: the
/// first column on a wide window.
List<Widget> statsContent(BuildContext context, LibraryStats stats) {
  final l = context.mtl;
  final dates = MaterialLocalizations.of(context);
  // By room taken; by count when no size is known at all.
  final sized = stats.bySite.any((r) => r.bytes > 0);
  return [
    StatsSection(
      title: l.desktopStatsBySite,
      child: StatsBars(
        rows: [
          for (final r in stats.bySite)
            (
              label: platformLabel(l, r.key),
              measure: sized ? r.bytes : r.count,
              value: _countAndSize(l, r.count, r.bytes),
            ),
        ],
      ),
    ),
    // A history that names no channel would give one bar of all.
    if (stats.byChannel.isNotEmpty)
      StatsSection(
        title: l.desktopStatsByChannel,
        child: StatsBars(
          rows: [
            for (final r in stats.byChannel)
              (
                label: r.key,
                measure: r.count,
                value: _countAndSize(l, r.count, r.bytes),
              ),
            if (stats.otherChannels case final rest?)
              (
                label: l.desktopStatsOtherChannels,
                measure: rest.count,
                value: _countAndSize(l, rest.count, rest.bytes),
              ),
            if (stats.unnamed > 0)
              (
                label: l.desktopStatsUnnamed,
                measure: stats.unnamed,
                value: l.transcriptsClips(stats.unnamed),
              ),
          ],
        ),
      ),
    StatsSection(
      title: l.desktopStatsByMonth,
      child: StatsBars(
        rows: [
          for (final r in stats.byMonth)
            (
              label: mtWesternDigits(dates.formatMonthYear(r.key)),
              measure: r.count,
              value: _countAndSize(l, r.count, r.bytes),
            ),
        ],
      ),
    ),
  ];
}

String _countAndSize(MTLocalizations l, int count, int bytes) =>
    mtMetaLine([l.transcriptsClips(count), if (bytes > 0) mtFormatSize(bytes)]);

/// **"Worth a look"**, across the page: never played, left partway, and
/// without a transcript, side by side when there is room. It suggests and
/// never deletes: a clip opens its page, where the user decides.
class StatsWorthALook extends StatelessWidget {
  const StatsWorthALook({
    super.key,
    required this.stats,
    required this.unfinished,
  });

  final LibraryStats stats;
  final List<StatsUnfinished> unfinished;

  /// How many clips each suggestion lists.
  static const _listed = 5;

  /// Narrower than this, three cards side by side would cut every title
  /// to a word.
  static const double _sideBySide = 640;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    int room(List<LibraryItem> items) =>
        items.fold(0, (sum, i) => sum + (i.sizeBytes ?? 0));
    final cards = [
      if (stats.neverPlayed.isNotEmpty)
        StatsSuggestion(
          title: l.desktopStatsNeverPlayed,
          meta: _countAndSize(
            l,
            stats.neverPlayed.length,
            room(stats.neverPlayed),
          ),
          lead: l.desktopStatsLargest,
          items: stats.neverPlayed.take(_listed).toList(),
          detail: (i) =>
              i.sizeBytes == null ? null : mtFormatSize(i.sizeBytes!),
          onOpen: (i) => _open(context, i),
        ),
      if (unfinished.isNotEmpty) _unfinished(context),
      if (stats.withoutText.isNotEmpty)
        StatsSuggestion(
          title: l.desktopStatsWithoutText,
          meta: l.transcriptsClips(stats.withoutText.length),
          lead: l.desktopStatsNewest,
          items: stats.withoutText.take(_listed).toList(),
          detail: (i) =>
              i.timestamp == null ? null : mtTimeAgo(context, i.timestamp!),
          onOpen: (i) => _open(context, i),
        ),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    Widget card(Widget child) => StatsCard(
      padding: const EdgeInsets.fromLTRB(MTSpace.lg, MTSpace.md, MTSpace.lg, 0),
      child: child,
    );
    return StatsSection(
      title: l.desktopStatsWorthALook,
      card: false,
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth >= _sideBySide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, c) in cards.indexed) ...[
                    if (i > 0) const SizedBox(width: MTSpace.lg),
                    Expanded(child: card(c)),
                  ],
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, c) in cards.indexed) ...[
                    if (i > 0) const SizedBox(height: MTSpace.md),
                    card(c),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _unfinished(BuildContext context) {
    final l = context.mtl;
    final at = {for (final u in unfinished) u.item.canonicalUrl: u.at};
    String clock(Duration d) => mtLtrRun(mtFormatDuration(d));
    return StatsSuggestion(
      title: l.desktopStatsNotFinished,
      meta: mtMetaLine([
        l.transcriptsClips(unfinished.length),
        l.desktopStatsLastAt(clock(unfinished.first.at)),
      ]),
      lead: l.desktopStatsLatest,
      items: [for (final u in unfinished.take(_listed)) u.item],
      detail: (i) =>
          at[i.canonicalUrl] == null ? null : clock(at[i.canonicalUrl]!),
      onOpen: (i) => _open(context, i),
    );
  }

  void _open(BuildContext context, LibraryItem item) =>
      GoRouter.of(context).go(EmberRoutes.item(item.canonicalUrl));
}
