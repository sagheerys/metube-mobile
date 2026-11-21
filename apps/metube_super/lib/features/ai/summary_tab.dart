import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import 'card_data.dart';
import 'summary_pane.dart';

/// The summary as the transcript sheet's second tab, its moments played
/// with [onMoment] as the transcript's lines are.
Widget Function(ScrollController scroll) summaryTab(
  SummaryClip clip,
  void Function(Duration at) onMoment, {
  bool inSheet = true,
}) =>
    (scroll) => SummaryPane(
      clip: clip,
      onMoment: onMoment,
      controller: scroll,
      inSheet: inSheet,
    );

SummaryClip summaryClipOf(PlaylistItem item) => (
  canonicalUrl: item.canonicalUrl,
  title: item.title,
  uploader: item.uploader,
  duration: item.duration,
);

SummaryClip summaryClipOfItem(LibraryItem item) => (
  canonicalUrl: item.canonicalUrl,
  title: item.title,
  uploader: item.uploader,
  duration: item.duration,
);

/// The summary as a tab beside a player on a tablet, after the
/// transcript; null where it does not show for [item].
MTVideoPanel? summaryPanel(
  ProviderContainer container,
  BuildContext context,
  PlaylistItem item,
  void Function(Duration at) onMoment,
) {
  final url = item.canonicalUrl;
  if (!container.read(summaryShownProvider(url))) return null;
  final has = container.read(cardUrlsProvider).valueOrNull?.contains(url);
  return MTVideoPanel(
    icon: (has ?? false) ? MTIcons.summaryOn : MTIcons.summary,
    label: context.mtl.aiSummary,
    builder: (context, _) => Padding(
      // The transcript's own padding, so the two tabs line up.
      padding: const EdgeInsets.fromLTRB(
        MTSpace.lg,
        MTSpace.md,
        MTSpace.lg,
        MTSpace.md,
      ),
      child: SummaryPane(clip: summaryClipOf(item), onMoment: onMoment),
    ),
  );
}
