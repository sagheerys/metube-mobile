import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/card_data.dart';
import '../../data/ai/privacy_data.dart';
import '../../data/transcripts_data.dart';
import '../../router.dart';
import 'summary_states.dart';

/// The summary tab of a clip with no card yet: what stands in the way, or
/// the offer with its cost and the text it would be made from. A clip
/// whose screen was read is offered a summary of what it showed, and of
/// what it said too once that is written down.
class SummaryOffer extends ConsumerWidget {
  const SummaryOffer({
    super.key,
    required this.textKey,
    required this.onTranscript,
    required this.onMake,
  });

  final TranscriptKey textKey;

  /// Shows the transcript tab, where a clip's speech is written down.
  final VoidCallback onTranscript;
  final VoidCallback onMake;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final transcript = ref.watch(transcriptForProvider(textKey));
    final screen = ref.watch(summaryScreenForProvider(textKey.canonicalUrl));
    if (transcript is AsyncLoading || screen is AsyncLoading) {
      return const Center(child: MTSpinner());
    }
    final text = transcript.valueOrNull;
    final said = text != null && !text.isEmpty;
    final shown = screen.valueOrNull != null;
    if (!said && !shown) {
      return SummaryFrame(
        title: l.desktopNoTranscriptTitle,
        message: l.aiSummaryNoText,
        actions: [
          SummaryLink(label: l.aiSummaryNoTextAction, onTap: onTranscript),
        ],
      );
    }
    final provider = ref.watch(cardProviderProvider);
    if (provider == null) {
      final off = ref.watch(aiOffProvider);
      return SummaryFrame(
        title: l.aiSummaryNone,
        message: off ? l.aiSummaryAiOff : l.aiSummaryNoProvider,
        actions: [
          SummaryLink(
            label: l.settings,
            icon: MTIcons.settings,
            onTap: () => context.go(EmberSettingsPane.provider.route),
          ),
        ],
      );
    }
    final estimate = ref.watch(cardEstimateProvider(textKey)).valueOrNull;
    final p = MTThemeX.of(context).palette;
    final small = Theme.of(context).textTheme.labelSmall;
    return SummaryFrame(
      title: l.aiSummaryNoneYet,
      message: estimate == null ? '' : costLine(l, estimate.tokens),
      note: mtName(provider.model),
      actions: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Said before it is asked for: a summary is never taken for
            // one of the clip's words alone when the screen went with it.
            if (shown)
              Padding(
                padding: const EdgeInsets.only(bottom: MTSpace.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MTIcon(
                      said ? MTIcons.mic : MTIcons.screenText,
                      size: MTSpace.md,
                      color: p.ink3,
                    ),
                    const SizedBox(width: MTSpace.xs),
                    Flexible(
                      child: Text(
                        said ? l.aiSummaryFromBoth : l.aiSummaryFromScreen,
                        style: small?.copyWith(color: p.ink2),
                      ),
                    ),
                  ],
                ),
              ),
            FilledButton.icon(
              icon: MTIcon(
                MTIcons.summary,
                size: MTSpace.lg,
                color: p.onAccent,
              ),
              label: Text(l.aiSummarize),
              onPressed: onMake,
            ),
            if (!said) ...[
              const SizedBox(height: MTSpace.sm),
              Text(
                l.aiSummaryScreenNote,
                textAlign: TextAlign.center,
                style: small?.copyWith(color: p.ink3),
              ),
              const SizedBox(height: MTSpace.xs),
              SummaryLink(
                label: l.aiSummaryTranscribeFirst,
                icon: MTIcons.mic,
                dim: true,
                onTap: onTranscript,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// The line before a card is asked for, in thousands: "about 9 thousand
/// tokens" is what a reader weighs, not "9,412".
String costLine(MTLocalizations l, int tokens) => tokens < 1000
    ? l.aiSummaryCostUnder
    : l.aiSummaryCost((tokens / 1000).round());
