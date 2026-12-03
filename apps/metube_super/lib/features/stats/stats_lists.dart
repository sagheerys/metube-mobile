import 'package:flutter/material.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_ui/mt_ui.dart';

import '../library/widgets/item_details_sheet.dart';
import 'stats_data.dart';
import 'stats_parts.dart';

/// **Worth a look**: what was never played here, what was begun and left,
/// and what has no transcript, each a few clips that open their details.
/// Nothing here deletes or changes a clip.
class StatsWorthALook extends StatelessWidget {
  const StatsWorthALook({
    super.key,
    required this.stats,
    required this.unfinished,
  });

  final LibraryStats stats;
  final List<StatsUnfinished> unfinished;

  /// How many clips each list shows.
  static const listed = 5;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final s = stats;
    int room(List<LibraryItem> items) =>
        items.fold(0, (sum, i) => sum + (i.sizeBytes ?? 0));
    final lists = [
      if (s.neverPlayed.isNotEmpty)
        _list(
          context,
          l.desktopStatsNeverPlayed,
          statsCountAndSize(l, s.neverPlayed.length, room(s.neverPlayed)),
          [
            for (final i in s.neverPlayed)
              (i, i.sizeBytes == null ? null : mtFormatSize(i.sizeBytes!)),
          ],
        ),
      if (unfinished.isNotEmpty)
        _list(
          context,
          l.statsNotFinished,
          l.transcriptsClips(unfinished.length),
          [
            for (final u in unfinished)
              (u.item, l.statsStoppedAt(mtLtrRun(mtFormatDuration(u.at)))),
          ],
        ),
      // Only while transcripts are on: off, every clip would be listed.
      if (s.withText > 0 && s.withoutText.isNotEmpty)
        _list(
          context,
          l.desktopStatsWithoutText,
          l.transcriptsClips(s.withoutText.length),
          [
            for (final i in s.withoutText)
              (
                i,
                i.timestamp == null ? null : mtTimeAgo(context, i.timestamp!),
              ),
          ],
        ),
    ];
    if (lists.isEmpty) return const SizedBox.shrink();
    final p = MTThemeX.of(context).palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: MTSpace.xl),
          child: Text(
            l.desktopStatsWorthALook,
            style: Theme.of(context).textTheme.titleSmall!
                .copyWith(color: p.ink2),
          ),
        ),
        ...lists,
      ],
    );
  }

  Widget _list(
    BuildContext context,
    String title,
    String meta,
    List<(LibraryItem, String?)> rows,
  ) => StatsCard(
    title: mtMetaLine([title, meta]),
    child: Column(
      children: [
        for (final (item, detail) in rows.take(listed))
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: MTForeignText(item.title, maxLines: 1),
            subtitle: detail == null ? null : Text(detail),
            onTap: () => showItemDetailsSheet(context, item),
          ),
      ],
    ),
  );
}

/// "3 clips · 1.2 GB", the size left out when none is known.
String statsCountAndSize(MTLocalizations l, int count, int bytes) =>
    mtMetaLine([l.transcriptsClips(count), if (bytes > 0) mtFormatSize(bytes)]);
