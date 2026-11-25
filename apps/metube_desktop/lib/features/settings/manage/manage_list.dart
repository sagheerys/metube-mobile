import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../router.dart';
import '../../stats/stats_page.dart' show westernDigits;
import 'manage_table.dart';

/// The transcripts of the row picked: how many and their size, a button
/// for them all, and each one with its clip and a cross of its own.
class ManagePicked extends StatelessWidget {
  const ManagePicked({
    super.key,
    required this.census,
    required this.pick,
    required this.titles,
    required this.all,
    required this.onShowAll,
    required this.onDelete,
  });

  final TranscriptCensus census;
  final TranscriptPick pick;
  final Map<String, String> titles;

  /// Every one listed, not the newest few.
  final bool all;
  final VoidCallback onShowAll;
  final ValueChanged<List<TranscriptEntry>> onDelete;

  /// The newest few at first: enough to judge a model by.
  static const firstFew = 5;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final texts = census.of(pick);
    final shown = all ? texts : texts.take(firstFew).toList();
    final clips = {for (final e in texts) e.canonicalUrl}.length;
    final bytes = texts.fold(0, (sum, e) => sum + e.bytes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: MTSpace.lg),
        Wrap(
          spacing: MTSpace.md,
          runSpacing: MTSpace.xs,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pickName(l, pick),
                  style: text.titleMedium?.copyWith(color: p.ink),
                ),
                Text(
                  mtMetaLine([
                    '${l.transcriptsManageCount(texts.length)} '
                        '${l.transcriptsManageForClips(clips)}',
                    mtFormatSmallSize(bytes),
                  ]),
                  style: text.bodySmall?.copyWith(color: p.ink2),
                ),
              ],
            ),
            MTLinkButton(
              label: l.transcriptsManageDeleteThese,
              icon: MTIcons.trash,
              danger: true,
              onPressed: texts.isEmpty ? null : () => onDelete(texts),
            ),
          ],
        ),
        const SizedBox(height: MTSpace.xs),
        for (final e in shown)
          _Text(
            entry: e,
            title: titles[e.canonicalUrl] ?? e.canonicalUrl,
            orphan: census.orphan(e),
            onDelete: () => onDelete([e]),
          ),
        if (!all && texts.length > shown.length)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: MTSpace.xs,
            children: [
              Text(
                l.transcriptsManageMore(texts.length - shown.length),
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
              MTLinkButton(
                label: l.transcriptsManageShowAll,
                onPressed: onShowAll,
              ),
            ],
          ),
      ],
    );
  }
}

class _Text extends StatelessWidget {
  const _Text({
    required this.entry,
    required this.title,
    required this.orphan,
    required this.onDelete,
  });

  final TranscriptEntry entry;
  final String title;
  final bool orphan;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final local = entry.fetchedAt.toLocal();
    final dates = MaterialLocalizations.of(context);
    final day = local.year == DateTime.now().year
        ? dates.formatShortMonthDay(local)
        : dates.formatShortDate(local);
    final meta = mtMetaLine([
      mtSpokenLanguageName(entry.language),
      if (entry.source == Transcript.translation && entry.model != null)
        mtLtrRun(entry.model!),
      westernDigits(day),
    ]);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: p.line,
            width: MTThemeX.of(context).hairline,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            // Opens the clip, to judge its text before deleting it.
            child: InkWell(
              onTap: () => context.go(EmberRoutes.item(entry.canonicalUrl)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: MTSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          mtName(title),
                          style: text.bodyMedium?.copyWith(color: p.ink),
                        ),
                        if (orphan)
                          Text(
                            l.transcriptsManageOrphan,
                            style: text.labelSmall?.copyWith(
                              color: p.accentInk,
                            ),
                          ),
                      ],
                    ),
                    Text(meta, style: text.labelSmall?.copyWith(color: p.ink3)),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l.transcriptsManageDeleteOne,
            onPressed: onDelete,
            icon: MTIcon(MTIcons.close, size: 16, color: p.ink3),
          ),
        ],
      ),
    );
  }
}
