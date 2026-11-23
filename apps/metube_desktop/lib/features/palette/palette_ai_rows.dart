import 'package:flutter/material.dart';
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_ui/mt_ui.dart';

import '../../shell/panel/summary_rows.dart' show mentionKindName;
import 'palette_model.dart';
import 'palette_rows.dart';

/// The palette's two sections from the summaries: what they hold, and
/// what the clips named. [pick] wraps each row as the palette's others,
/// so the arrows and Enter reach them in the order they are drawn.
List<Widget> paletteSummarySections({
  required MTLocalizations l,
  required PaletteResults results,
  required String query,
  required Widget Function(String spoken, Widget Function(bool on) build) pick,
}) => [
  if (results.summaries.isNotEmpty) PaletteHeader(l.aiSearchSummaries),
  for (final match in results.summaries)
    pick(
      SummaryHitRow.spoken(l, match),
      (on) => SummaryHitRow(match: match, query: query, selected: on),
    ),
  if (results.mentions.isNotEmpty) PaletteHeader(l.aiSearchMentions),
  for (final match in results.mentions)
    pick(
      MentionHitRow.spoken(l, match),
      (on) => MentionHitRow(match: match, query: query, selected: on),
    ),
];

/// A clip's summary that holds the words: the key point at its moment, or
/// the paragraph, the words lit, and the clip it is about.
class SummaryHitRow extends StatelessWidget {
  const SummaryHitRow({
    super.key,
    required this.match,
    required this.query,
    required this.selected,
  });

  final SummaryMatch match;
  final String query;
  final bool selected;

  static String spoken(MTLocalizations l, SummaryMatch match) => [
    if (match.hit.at case final at?) mtFormatDuration(at),
    match.hit.text,
    match.item.title,
  ].join(l.listSeparator);

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final line = match.hit.text;
    return PaletteRow(
      icon: MTIcons.summary,
      selected: selected,
      lead: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PaletteCover(item: match.item),
          if (match.hit.at case final at?) ...[
            const SizedBox(width: MTSpace.sm),
            // A time reads left to right in either language.
            Text(
              mtLtrRun(mtFormatDuration(at)),
              style: text.labelMedium?.tabular.copyWith(
                color: p.accentInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: text.bodyMedium?.copyWith(color: p.ink),
              children: paletteLit(line, query, p),
            ),
            textDirection: mtForeignLine(context, line).$1,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            match.item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
  }
}

/// A name the clips mentioned: the name lit, what it is, and in how many
/// clips; it opens the first of them at the moment it was named.
class MentionHitRow extends StatelessWidget {
  const MentionHitRow({
    super.key,
    required this.match,
    required this.query,
    required this.selected,
  });

  final MentionMatch match;
  final String query;
  final bool selected;

  static String spoken(MTLocalizations l, MentionMatch match) => [
    match.mention.name,
    mentionKindName(l, match.mention.kind),
    l.aiSearchMentionClips(match.mention.clips.length),
  ].join(l.listSeparator);

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final name = match.mention.name;
    return PaletteRow(
      icon: MTIcons.link,
      selected: selected,
      lead: PaletteCover(item: match.item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: text.bodyMedium?.copyWith(color: p.ink),
              children: paletteLit(name, query, p),
            ),
            // A name is kept as it was said, often in another script.
            textDirection: mtForeignLine(context, name).$1,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            mtMetaLine([
              mentionKindName(l, match.mention.kind),
              l.aiSearchMentionClips(match.mention.clips.length),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
  }
}
