import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/card_data.dart';

/// The transcript alone, or the transcript and the summary as tabs once
/// the summary applies to the clip: a provider is set up, or the clip has
/// a card. Decided as it is shown, so a provider still loading when the
/// sheet opened adds the tab as soon as it is known.
class ClipTextSwitch extends ConsumerWidget {
  const ClipTextSwitch({
    super.key,
    required this.url,
    required this.summary,
    required this.onPick,
    required this.text,
    required this.summaryView,
    this.onClose,
  });

  final String url;

  /// The summary is the tab chosen.
  final bool summary;
  final ValueChanged<bool> onPick;
  final Widget Function() text;
  final Widget Function() summaryView;

  /// Closes the panel the tabs sit in; null in a sheet.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(summaryShownProvider(url))) return text();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipTextTabs(
          summary: summary,
          onPick: onPick,
          onClose: summary ? onClose : null,
        ),
        const SizedBox(height: MTSpace.sm),
        Expanded(child: summary ? summaryView() : text()),
      ],
    );
  }
}

/// The transcript and the summary as two tabs over one sheet. The
/// summary is a tab rather than a fifth button under the video: that row
/// is full at a phone's width, and one more pushes "More" off the screen.
class ClipTextTabs extends StatelessWidget {
  const ClipTextTabs({
    super.key,
    required this.summary,
    required this.onPick,
    this.onClose,
  });

  /// The summary is the tab shown.
  final bool summary;
  final ValueChanged<bool> onPick;

  /// Closes the panel the tabs sit in; the transcript's heading carries a
  /// close button of its own, so this is given for the summary alone.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: MTSpace.xs,
            runSpacing: MTSpace.xs,
            children: [
              MTPanelTab(
                icon: MTIcons.transcript,
                label: l.transcript,
                selected: !summary,
                onTap: () => onPick(false),
              ),
              MTPanelTab(
                icon: MTIcons.summary,
                label: l.aiSummary,
                selected: summary,
                onTap: () => onPick(true),
              ),
            ],
          ),
        ),
        if (onClose case final close?)
          IconButton(
            onPressed: close,
            tooltip: MaterialLocalizations.of(context).closeButtonLabel,
            icon: const MTIcon(MTIcons.close),
          ),
      ],
    );
  }
}
