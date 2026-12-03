import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/provider_data.dart';
import '../ai/provider_parts.dart' show groupedTokens;
import '../settings/settings_sections.dart';
import 'stats_data.dart';
import 'stats_parts.dart';

/// **This month**: the tokens spent from this phone and their estimated
/// amount, as the provider page counts them, with one bar split by task.
/// The bar is the accent alone at lighter shades, so no new colour comes
/// in; the provider page holds the rest.
class StatsUsageCard extends ConsumerWidget {
  const StatsUsageCard({super.key});

  /// The accent's strength for each part, the largest first.
  static const shades = [1.0, 0.7, 0.45, 0.25];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final state = ref.watch(aiProviderStateProvider).valueOrNull;
    final month = ref.watch(aiUsageProvider).valueOrNull;
    final total = month?.total.tokens ?? 0;
    final local = state?.settings?.local ?? false;
    final amount = month == null || state == null
        ? null
        : AiLedger.amountOf(month, state.prices);
    final hint = local
        ? l.aiProviderUsageLocal
        : total == 0
        ? null
        : amount != null
        ? l.aiProviderUsageAmount(mtLtrRun('\$${amount.toStringAsFixed(2)}'))
        : l.aiProviderUsageNoPrice;
    final parts = month == null ? const <StatsUse>[] : usageOf(month);
    return StatsCard(
      title: l.statsThisMonth,
      action: MTLinkButton(
        label: l.details,
        onPressed: () => context.go(SettingsPane.provider.route),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.aiProviderUsedTokens(groupedTokens(total)),
            style: text.bodySmall!.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (hint != null)
            Text(hint, style: text.labelSmall!.copyWith(color: p.ink3)),
          if (parts.isNotEmpty) ...[
            const SizedBox(height: MTSpace.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(MTRadius.pill),
              child: SizedBox(
                height: MTSpace.sm,
                // Stretched: a coloured box with no child of its own has
                // no height to give.
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, part) in parts.indexed)
                      Expanded(
                        // Thousandths, so a small part still shows.
                        flex: (part.tokens * 1000 / total).round().clamp(
                          1,
                          1000,
                        ),
                        child: ColoredBox(
                          color: p.accent.withValues(alpha: shades[i]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: MTSpace.xs),
            Wrap(
              spacing: MTSpace.md,
              runSpacing: MTSpace.xxs,
              children: [
                for (final (i, part) in parts.indexed)
                  _Legend(
                    color: p.accent.withValues(alpha: shades[i]),
                    label: mtMetaLine([
                      _taskName(l, part.task),
                      mtLtrRun('${(part.tokens * 100 / total).round()}%'),
                    ]),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A task's name as the ledger keeps it; the rest, and any task this
/// version does not know, under "Other".
String _taskName(MTLocalizations l, String? task) => switch (task) {
  'summary' => l.aiTaskSummary,
  'translation' => l.aiTaskTranslation,
  'tags' => l.aiTaskTags,
  'questions' => l.aiTaskQuestions,
  Hearing.task => l.desktopSharedCardSpeech,
  ScreenSeeing.task => l.desktopScreenTitle,
  _ => l.platformOther,
};

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: MTSpace.sm,
          height: MTSpace.sm,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(MTRadius.badge),
          ),
        ),
        const SizedBox(width: MTSpace.xxs),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall!
                .copyWith(color: p.ink2),
          ),
        ),
      ],
    );
  }
}
