import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../ai/ai_ends.dart';
import '../../library/library_providers.dart';
import 'manage_delete.dart';

/// The transcripts of the row picked, the newest few first, each with its
/// clip and a cross of its own. The button for them all sits at the foot
/// of the screen, where a thumb reaches it.
class ManagePicked extends ConsumerWidget {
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
  final bool all;
  final VoidCallback onShowAll;
  final ValueChanged<List<TranscriptEntry>> onDelete;

  /// The newest few at first: enough to judge a model by.
  static const firstFew = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        const SizedBox(height: MTSpace.xs),
        for (final e in shown)
          _Text(
            entry: e,
            title: titles[e.canonicalUrl] ?? e.canonicalUrl,
            orphan: census.orphan(e),
            onOpen: () => _open(context, ref, e.canonicalUrl),
            onDelete: () => onDelete([e]),
          ),
        if (!all && texts.length > shown.length)
          Row(
            children: [
              Flexible(
                child: Text(
                  l.transcriptsManageMore(texts.length - shown.length),
                  style: text.labelSmall?.copyWith(color: p.ink3),
                ),
              ),
              TextButton(
                onPressed: onShowAll,
                child: Text(l.transcriptsManageShowAll),
              ),
            ],
          ),
      ],
    );
  }

  /// The clip's text over the library, as a tapped notification opens it:
  /// the phone has no page per clip.
  void _open(BuildContext context, WidgetRef ref, String url) {
    context.go('/');
    ref.read(highlightedItemProvider.notifier).state = url;
    ref.read(aiOpenProvider.notifier).state = (
      canonicalUrl: url,
      summary: false,
    );
  }
}

class _Text extends StatelessWidget {
  const _Text({
    required this.entry,
    required this.title,
    required this.orphan,
    required this.onOpen,
    required this.onDelete,
  });

  final TranscriptEntry entry;
  final String title;
  final bool orphan;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final local = entry.fetchedAt.toLocal();
    final dates = MaterialLocalizations.of(context);
    final meta = mtMetaLine([
      mtSpokenLanguageName(entry.language),
      if (entry.source == Transcript.translation && entry.model != null)
        mtLtrRun(entry.model!),
      mtWesternDigits(
        local.year == DateTime.now().year
            ? dates.formatShortMonthDay(local)
            : dates.formatShortDate(local),
      ),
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
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mtName(title),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: p.ink),
                    ),
                    if (orphan)
                      Text(
                        l.transcriptsManageOrphan,
                        style: text.labelSmall?.copyWith(color: p.accentInk),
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
            icon: MTIcon(MTIcons.close, size: 18, color: p.ink3),
          ),
        ],
      ),
    );
  }
}
