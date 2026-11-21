import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../data/ai/card_data.dart';
import 'panel/details_view.dart';
import 'panel/queue_view.dart';
import 'panel/summary_view.dart';
import 'panel/transcript_view.dart';
import 'shell_metrics.dart';
import 'panel/panel_tabs.dart';

/// The panel's faces, in the order their tabs stand.
enum PanelTab { transcript, summary, upNext, details }

/// Asks the shell to show one of the panel's faces, from anywhere: a new
/// request each time, so asking for the same face twice still reaches it.
final panelTabRequestProvider = StateProvider<PanelTabRequest?>((ref) => null);

final class PanelTabRequest {
  PanelTabRequest(this.tab);

  final PanelTab tab;
}

/// The side panel: the transcript following playback, the clip's summary,
/// what comes next, and the clip's details.
class EmberRightPanel extends ConsumerWidget {
  const EmberRightPanel({
    super.key,
    required this.tab,
    required this.onTab,
    required this.state,
    required this.player,
  });

  final PanelTab tab;
  final ValueChanged<PanelTab> onTab;
  final MTPlayerState state;
  final MTPlayer player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = MTThemeX.of(context).palette;
    final l = context.mtl;
    final current = state.current;
    final summary =
        current != null &&
        ref.watch(summaryShownProvider(current.canonicalUrl));
    // The summary hidden again (its provider removed), the transcript stands
    // in rather than an empty face.
    final shown = tab == PanelTab.summary && !summary
        ? PanelTab.transcript
        : tab;
    return Container(
      width: EmberShellSize.panel,
      decoration: BoxDecoration(
        color: p.bg,
        border: BorderDirectional(
          start: BorderSide(
            color: p.line,
            width: MTThemeX.of(context).hairline,
          ),
        ),
      ),
      padding: const EdgeInsets.all(MTSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTabs<PanelTab>(
            faces: [
              (PanelTab.transcript, l.transcript),
              if (summary) (PanelTab.summary, l.aiSummary),
              (PanelTab.upNext, l.upNext),
              (PanelTab.details, l.details),
            ],
            chosen: shown,
            onChoose: onTab,
          ),
          const SizedBox(height: MTSpace.lg),
          if (current == null)
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: MTEmptyFrame(
                    title: l.desktopNothingPlaying,
                    message: l.desktopNothingPlayingHint,
                  ),
                ),
              ),
            )
          else ...[
            Builder(
              builder: (context) {
                // Its own direction, the interface's side: a Latin title
                // in the Arabic panel sat on the far side otherwise.
                final (direction, align) = mtForeignLine(
                  context,
                  current.title,
                );
                return Text(
                  current.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: direction,
                  textAlign: align,
                  style: Theme.of(context).textTheme.titleSmall,
                );
              },
            ),
            const SizedBox(height: MTSpace.md),
            Expanded(
              // One face gives way to the next with a short cross-fade and a
              // rise of a few points, not a cut.
              child: AnimatedSwitcher(
                duration: mtMotionDuration(context, MTMotion.fast),
                switchInCurve: MTMotion.entrance,
                switchOutCurve: MTMotion.exit,
                transitionBuilder: (child, motion) => FadeTransition(
                  opacity: motion,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.01),
                      end: Offset.zero,
                    ).animate(motion),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(shown),
                  child: switch (shown) {
                    PanelTab.transcript => TranscriptView(
                      item: current,
                      player: player,
                    ),
                    PanelTab.summary => SummaryView(
                      item: current,
                      player: player,
                      onTranscript: () => onTab(PanelTab.transcript),
                    ),
                    PanelTab.upNext => QueueView(state: state, player: player),
                    PanelTab.details => DetailsView(item: current),
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
