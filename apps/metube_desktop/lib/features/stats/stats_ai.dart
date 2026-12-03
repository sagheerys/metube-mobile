import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/auto_tags_data.dart';
import '../../data/ai/batch_plan.dart';
import '../../data/ai/card_data.dart';
import '../../data/library_data.dart';
import '../../router.dart';
import '../ai/batch/batch_button.dart';
import '../ai/batch/retag_dialog.dart';
import 'stats_ai_data.dart';
import 'stats_parts.dart';

/// **"AI in your library"**, the second column's head: what AI made for
/// the clips with a way to do the rest; before a provider, one quiet offer;
/// with AI stopped, only that it is stopped.
class StatsAiSection extends ConsumerWidget {
  const StatsAiSection({super.key, required this.count});

  /// The clips in the library, which every share is of.
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    return StatsSection(
      title: l.desktopStatsAi,
      card: false,
      child: switch (ref.watch(statsAiProvider)) {
        StatsAi.none => StatsNote(
          title: l.desktopStatsAiOptional,
          body: l.desktopStatsAiOptionalBody,
          button: FilledButton(
            onPressed: () => context.go(EmberSettingsPane.provider.route),
            child: Text(l.aiProviderAddKey),
          ),
        ),
        StatsAi.off => StatsNote(
          title: l.desktopStatsAiOff,
          body: l.desktopStatsAiOffBody,
        ),
        StatsAi.on => _Made(count: count),
      },
    );
  }
}

class _Made extends ConsumerWidget {
  const _Made({required this.count});

  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final made = ref.watch(statsAiCountsProvider).valueOrNull;
    if (made == null) return const StatsCard(child: SizedBox.shrink());
    final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
    final cost = ref.watch(statsSummaryCostProvider).valueOrNull;
    final summarise = ref.watch(cardProviderProvider) != null;
    final tagsOn = ref.watch(autoTagsOnProvider).valueOrNull ?? false;
    final tagger = ref.watch(autoTagModelProvider) != null;
    final untagged = count - made.tagged;
    double share(int n) => (n / count).clamp(0, 1).toDouble();
    final rest = made.summarized < count;
    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatsAiRow(
            first: true,
            title: l.aiTaskSummary,
            line: mtMetaLine([
              l.desktopStatsOfClips(count, made.summarized),
              if (rest && cost != null && cost > 0)
                l.desktopStatsRestCost((cost / 1000).ceil()),
            ]),
            share: share(made.summarized),
            action: rest && summarise
                ? MTLinkButton(
                    label: l.desktopStatsSummarizeRest,
                    onPressed: () => unawaited(
                      runBatchFlow(
                        context,
                        ref,
                        BatchTask.summary,
                        statsWhere,
                        items,
                      ),
                    ),
                  )
                : null,
          ),
          StatsAiRow(
            title: l.aiTaskTranslation,
            line: mtMetaLine([
              l.transcriptsClips(made.translated),
              for (final e in made.byLanguage)
                '${mtSpokenLanguageName(e.key)} ${e.value}',
            ]),
            share: share(made.translated),
          ),
          // The AI's tags only while they are on: hidden, the library does
          // not show them either.
          if (tagsOn)
            StatsAiRow(
              title: l.aiTaskTags,
              line: l.desktopStatsTaggedLine(made.tagged, untagged),
              share: share(made.tagged),
              action: untagged > 0 && tagger
                  ? MTLinkButton(
                      label: l.desktopStatsTagRest,
                      onPressed: () => unawaited(_tagRest(context, ref)),
                    )
                  : null,
            ),
          StatsAiRow(
            title: l.desktopScreenTitle,
            line: l.transcriptsClips(made.screen),
            share: share(made.screen),
          ),
        ],
      ),
    );
  }

  /// The library's own "tag again" flow, given only the clips without a
  /// tag from the AI: its dialog counts them and says the cost first.
  Future<void> _tagRest(BuildContext context, WidgetRef ref) async {
    final view = await ref.read(autoTagViewProvider.future);
    final items = await ref.read(libraryItemsProvider.future);
    if (!context.mounted) return;
    final List<LibraryItem> rest = [
      for (final i in items)
        if (view.of(i.canonicalUrl).isEmpty) i,
    ];
    await runRetagFlow(context, ref, statsWhere, rest);
  }
}
