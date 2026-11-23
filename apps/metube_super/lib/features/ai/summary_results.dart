import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart' show SearchText;
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import '../transcripts/transcript_moment.dart';
import '../transcripts/transcript_openers.dart';
import '../transcripts/transcript_results.dart' show ResultThumb;
import 'card_data.dart';
import 'privacy_data.dart';
import 'summary_rows.dart' show mentionKindName;

/// Every card in the summaries' language by clip, for the library's search
/// to look through.
final searchedCardsProvider = FutureProvider<Map<String, ClipCard>>((
  ref,
) async {
  final store = ref.watch(aiArtifactStoreProvider);
  final language = ref.watch(cardLanguageProvider);
  ref.watch(cardUrlsProvider);
  if (store == null) return const {};
  return {
    await for (final a in store.readAll(kind: ClipCard.kind))
      if (a.id.language == language)
        a.id.canonicalUrl: ?ClipCard.fromJson(a.data),
  };
});

Map<String, LibraryItem> _byUrl(Ref ref) => {
  for (final i in ref.watch(libraryItemsProvider).valueOrNull ?? const [])
    i.canonicalUrl: i,
};

String _query(Ref ref) => ref.watch(libraryViewProvider.select((o) => o.query));

/// The clips whose summaries hold the library's search words, each once.
final summaryResultsProvider = Provider<List<(LibraryItem, CardHit)>>((ref) {
  final cards = ref.watch(searchedCardsProvider).valueOrNull ?? const {};
  final items = _byUrl(ref);
  return [
    for (final hit in searchCards(cards, _query(ref)))
      if (items[hit.canonicalUrl] case final item?) (item, hit),
  ].take(SummaryResultsSliver.maxClips).toList();
});

/// The names the clips mentioned that hold the search words, each with the
/// clips in the library that named it.
final mentionResultsProvider =
    Provider<List<(MentionHit, List<(LibraryItem, Duration?)>)>>((ref) {
      final cards = ref.watch(searchedCardsProvider).valueOrNull ?? const {};
      final items = _byUrl(ref);
      return [
        for (final m in searchMentions(cards, _query(ref)))
          if ([
                for (final c in m.clips)
                  if (items[c.canonicalUrl] case final item?) (item, c.at),
              ]
              case final clips when clips.isNotEmpty)
            (m, clips),
      ].take(SummaryResultsSliver.maxClips).toList();
    });

/// Below what was said: what the summaries hold, then what the clips
/// named. Each opens where it leads: a key point plays from its moment, a
/// paragraph opens the clip's summary.
class SummaryResultsSliver extends ConsumerWidget {
  const SummaryResultsSliver({super.key});

  static const maxClips = 20;

  /// Clips listed under a name; the rest are in each clip's summary.
  static const maxUnderName = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final summaries = ref.watch(summaryResultsProvider);
    final mentions = ref.watch(mentionResultsProvider);
    final query = ref.watch(libraryViewProvider.select((o) => o.query));
    if (summaries.isEmpty && mentions.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: MTSpace.pagePad),
      sliver: SliverList.list(
        children: [
          if (summaries.isNotEmpty) ...[
            const SizedBox(height: MTSpace.lg),
            MTSectionHeader(title: l.aiSearchSummaries),
            for (final (item, hit) in summaries)
              _SummaryHit(item: item, hit: hit, query: query),
          ],
          if (mentions.isNotEmpty) ...[
            const SizedBox(height: MTSpace.lg),
            MTSectionHeader(title: l.aiSearchMentions),
            for (final (mention, clips) in mentions)
              _MentionHit(mention: mention, clips: clips, query: query),
          ],
        ],
      ),
    );
  }
}

/// [line] with the words of [query] lit.
TextSpan _lit(String line, String query, TextStyle? base, MTPalette p) {
  var at = 0;
  final spans = <TextSpan>[];
  for (final (start, end) in SearchText.matchRanges(line, query)) {
    if (start > at) spans.add(TextSpan(text: line.substring(at, start)));
    spans.add(
      TextSpan(
        text: line.substring(start, end),
        style: TextStyle(color: p.accentInk, fontWeight: FontWeight.w700),
      ),
    );
    at = end;
  }
  if (at < line.length) spans.add(TextSpan(text: line.substring(at)));
  return TextSpan(style: base, children: spans);
}

class _SummaryHit extends StatelessWidget {
  const _SummaryHit({
    required this.item,
    required this.hit,
    required this.query,
  });

  final LibraryItem item;
  final CardHit hit;
  final String query;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    void openSummary() =>
        showTranscriptSheet(context, item, query, summaryFirst: true);
    final (titleDirection, titleAlign) = mtForeignLine(context, item.title);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: openSummary,
            child: Row(
              children: [
                ResultThumb(item: item),
                const SizedBox(width: MTSpace.sm),
                Expanded(
                  child: Text(
                    item.title,
                    textDirection: titleDirection,
                    textAlign: titleAlign,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                MTIcon(MTIcons.summary, size: 18, color: p.ink3),
              ],
            ),
          ),
          if (hit.at case final at?)
            TranscriptMomentRow(
              item: item,
              start: at,
              text: hit.text,
              query: query,
            )
          else
            InkWell(
              onTap: openSummary,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
                child: Text.rich(
                  _lit(hit.text, query, text.bodySmall, p),
                  textDirection: mtForeignLine(context, hit.text).$1,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MentionHit extends StatelessWidget {
  const _MentionHit({
    required this.mention,
    required this.clips,
    required this.query,
  });

  final MentionHit mention;
  final List<(LibraryItem, Duration?)> clips;
  final String query;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            _lit(
              mention.name,
              query,
              text.bodyMedium!.copyWith(fontWeight: FontWeight.w700),
              p,
            ),
            // A name is kept as it was said, often in another script.
            textDirection: mtForeignLine(context, mention.name).$1,
          ),
          Text(
            mtMetaLine([
              mentionKindName(l, mention.kind),
              l.aiSearchMentionClips(clips.length),
            ]),
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
          // Each clip that named it, played from where it did.
          for (final (item, at) in clips.take(
            SummaryResultsSliver.maxUnderName,
          ))
            TranscriptMomentRow(
              item: item,
              start: at ?? Duration.zero,
              text: item.title,
              query: '',
              maxLines: 1,
            ),
        ],
      ),
    );
  }
}
