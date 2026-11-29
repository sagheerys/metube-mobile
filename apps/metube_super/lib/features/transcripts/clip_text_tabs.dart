import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/ask_data.dart';
import '../ai/card_data.dart';

/// The tabs over a clip's text sheet.
enum ClipTextTab { text, summary, ask }

/// The transcript alone, or with the summary and "Ask" as tabs beside it
/// once they apply: the summary once a provider is set up or the clip has
/// a card, "Ask" once questions are on with a model to ask. Decided as it
/// is shown, so a provider still loading when the sheet opened adds the
/// tabs as soon as it is known.
class ClipTextSwitch extends ConsumerWidget {
  const ClipTextSwitch({
    super.key,
    required this.url,
    required this.tab,
    required this.onPick,
    required this.text,
    this.summaryView,
    this.askView,
    this.onClose,
  });

  final String url;

  /// The tab chosen; the transcript when it is not shown.
  final ClipTextTab tab;
  final ValueChanged<ClipTextTab> onPick;
  final Widget Function() text;
  final Widget Function()? summaryView;
  final Widget Function()? askView;

  /// Closes the panel the tabs sit in; null in a sheet.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = summaryView != null && ref.watch(summaryShownProvider(url));
    final ask = askView != null && ref.watch(askOfferedProvider);
    if (!summary && !ask) return text();
    final shown = switch (tab) {
      ClipTextTab.summary when summary => ClipTextTab.summary,
      ClipTextTab.ask when ask => ClipTextTab.ask,
      _ => ClipTextTab.text,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipTextTabs(
          tab: shown,
          summary: summary,
          ask: ask,
          onPick: onPick,
          onClose: shown == ClipTextTab.text ? null : onClose,
        ),
        const SizedBox(height: MTSpace.sm),
        Expanded(
          child: switch (shown) {
            ClipTextTab.summary => summaryView!(),
            ClipTextTab.ask => askView!(),
            ClipTextTab.text => text(),
          },
        ),
      ],
    );
  }
}

/// The transcript, the summary and "Ask" as tabs over one sheet. They are
/// tabs rather than more buttons under the video: that row is full at a
/// phone's width, and one more pushes "More" off the screen.
class ClipTextTabs extends StatelessWidget {
  const ClipTextTabs({
    super.key,
    required this.tab,
    required this.onPick,
    this.summary = true,
    this.ask = false,
    this.onClose,
  });

  /// The tab shown.
  final ClipTextTab tab;
  final ValueChanged<ClipTextTab> onPick;

  /// Which of the two tabs beside the transcript show.
  final bool summary;
  final bool ask;

  /// Closes the panel the tabs sit in; the transcript's heading carries a
  /// close button of its own, so this is given for the other tabs alone.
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
                selected: tab == ClipTextTab.text,
                onTap: () => onPick(ClipTextTab.text),
              ),
              if (summary)
                MTPanelTab(
                  icon: MTIcons.summary,
                  label: l.aiSummary,
                  selected: tab == ClipTextTab.summary,
                  onTap: () => onPick(ClipTextTab.summary),
                ),
              if (ask)
                MTPanelTab(
                  icon: MTIcons.help,
                  label: l.askTab,
                  selected: tab == ClipTextTab.ask,
                  onTap: () => onPick(ClipTextTab.ask),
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
