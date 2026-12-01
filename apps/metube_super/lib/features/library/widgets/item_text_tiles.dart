import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../ai/card_data.dart';
import '../../ai/hear_entry.dart';
import '../../screen/screen_entry.dart';
import '../../transcripts/refetch.dart';
import '../../transcripts/transcript_openers.dart';
import '../../transcripts/transcripts_state.dart';

/// The clip menu's rows to read it without playing: its transcript, and
/// its summary beside it. Only for a clip with a transcript, since the
/// summary opens in the same sheet; the index stays empty while
/// transcripts are off.
class ItemTextTiles extends ConsumerWidget {
  const ItemTextTiles({super.key, required this.item, required this.host});

  final LibraryItem item;

  /// The screen under the menu, which outlives it and opens the sheet.
  final BuildContext host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.mtl;
    final p = MTThemeX.of(context).palette;
    final url = item.canonicalUrl;
    final hasText =
        ref.watch(transcriptIndexProvider).valueOrNull?.contains(url) ?? false;
    if (!hasText) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RefetchTile(item: item, host: host),
          HearMenuTile(item: item, host: host),
          ScreenMenuTile(item: item, host: host),
        ],
      );
    }
    final has = ref.watch(cardUrlsProvider).valueOrNull?.contains(url) ?? false;
    void open({required bool summary}) {
      Navigator.pop(context);
      showTranscriptSheet(host, item, '', summaryFirst: summary);
    }

    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: MTIcon(MTIcons.transcript, color: p.ink2),
          title: Text(l10n.transcript, style: style),
          onTap: () => open(summary: false),
        ),
        if (ref.watch(summaryShownProvider(url)))
          ListTile(
            leading: MTIcon(
              has ? MTIcons.summaryOn : MTIcons.summary,
              color: p.ink2,
            ),
            title: Text(l10n.aiSummary, style: style),
            trailing: has
                ? Text(
                    l10n.aiSummaryHas,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: p.ink3),
                  )
                : null,
            onTap: () => open(summary: true),
          ),
        ScreenMenuTile(item: item, host: host),
      ],
    );
  }
}
