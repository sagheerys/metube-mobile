import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/card_data.dart';
import '../../shell/panel/summary_view.dart';
import '../../shell/pill.dart';
import '../../shell/shell_metrics.dart';
import '../library/platform_label.dart';

/// The way back to the clip, its title and source, and what the room does.
class ReadingHeader extends ConsumerWidget {
  const ReadingHeader({
    super.key,
    required this.item,
    required this.video,
    required this.export,
    required this.onBack,
    this.languages = const [],
  });

  final PlaylistItem item;

  /// The transcript's languages to choose between.
  final List<Widget> languages;

  /// The export button, once there is a transcript to export.
  final Widget? export;

  /// The picture above the title, when the window has no room beside.
  final Widget? video;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final meta = readingMetaOf(l, item);
    final url = item.canonicalUrl;
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: MTSpace.sm,
            runSpacing: MTSpace.sm,
            children: [
              EmberPill(
                label: l.desktopReadingBack,
                icon: MTIcons.back,
                mirrored: true,
                selected: false,
                onTap: onBack,
              ),
              ?export,
              // The clip's summary, beside its text: it opens in the side
              // panel, filled once there is one.
              if (ref.watch(summaryShownProvider(url)))
                EmberPill(
                  label: l.aiSummary,
                  icon: ref.watch(clipCardProvider(url)).valueOrNull == null
                      ? MTIcons.summary
                      : MTIcons.summaryOn,
                  selected: false,
                  onTap: () => unawaited(showSummary(ref, item)),
                ),
              ...languages,
            ],
          ),
          const SizedBox(height: MTSpace.lg),
          if (video case final video?) ...[
            Center(
              child: SizedBox(width: EmberShellSize.readingVideo, child: video),
            ),
            const SizedBox(height: MTSpace.lg),
          ],
          Text(
            item.title,
            textDirection: mtTextDirectionOf(
              item.title,
              Directionality.of(context),
            ),
            style: text.headlineSmall?.copyWith(color: p.ink),
          ),
          const SizedBox(height: MTSpace.xxs),
          Text(meta, style: text.bodySmall?.copyWith(color: p.ink3)),
          const SizedBox(height: MTSpace.sm),
          Text(
            l.desktopReadingHint,
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
  }
}

/// The line under the title: channel, site and length.
String readingMetaOf(MTLocalizations l, PlaylistItem item) => mtMetaLine([
  ?item.uploader,
  platformLabel(l, MediaPlatform.detect(item.canonicalUrl)),
  if (item.duration case final d?) mtFormatDuration(d),
]);
