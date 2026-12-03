import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/provider_data.dart';
import '../../router.dart';
import '../settings/provider/provider_usage.dart';
import 'stats_parts.dart';

/// A feature's share of the month, for the bar and its legend.
typedef StatsUse = ({AiTask task, int tokens});

/// The month's tokens by feature, the largest first: the order the bar's
/// shades fade in.
List<StatsUse> statsUses(AiMonth? month) => [
  for (final e
      in (month?.byTask.entries ?? const <MapEntry<String, AiTally>>[]))
    if (AiTask.values.asNameMap()[e.key] case final t? when e.value.tokens > 0)
      (task: t, tokens: e.value.tokens),
]..sort((a, b) => b.tokens.compareTo(a.tokens));

/// **"This month"**: the tokens the provider counted, about what they cost
/// by the user's price table, the cap when one is set, and one bar split
/// by feature. The provider page has the details.
class StatsUsage extends ConsumerWidget {
  const StatsUsage({super.key});

  /// Each feature's shade of the accent, the largest first: one colour,
  /// fading, so no feature takes a colour of its own. A fifth and later
  /// share the last.
  static const _shades = [1.0, 0.7, 0.45, 0.25];

  static const double _thickness = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final state = ref.watch(aiProviderStateProvider).valueOrNull;
    final month = ref.watch(aiUsageProvider).valueOrNull;
    final local = state?.settings?.local ?? false;
    final total = month?.total.tokens ?? 0;
    final cap = state?.budget.tokens;
    final amount = month == null || local || total == 0
        ? null
        : AiLedger.amountOf(month, state?.prices ?? const {});
    final uses = statsUses(month);
    double shade(int i) => _shades[i.clamp(0, _shades.length - 1)];
    final round = BorderRadius.circular(_thickness / 2);
    return StatsSection(
      title: l.desktopStatsThisMonth,
      action: MTLinkButton(
        label: l.details,
        onPressed: () => context.go(EmberSettingsPane.provider.route),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              mtMetaLine([
                if (cap != null && !local)
                  l.aiProviderUsedOfCap(
                    groupedTokens(total),
                    groupedTokens(cap),
                  )
                else
                  l.aiProviderUsedTokens(groupedTokens(total)),
                if (amount != null)
                  l.desktopStatsAboutAmount(
                    mtLtrRun('\$${amount.toStringAsFixed(2)}'),
                  ),
              ]),
              style: text.titleSmall?.copyWith(color: p.ink),
            ),
            if (uses.isNotEmpty) ...[
              const SizedBox(height: MTSpace.sm),
              // The bar is the legend's picture; the legend is the reading,
              // so a screen reader is given the legend alone.
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: round,
                  child: Container(
                    height: _thickness,
                    color: p.cardAlt,
                    child: Row(
                      // A part has no height of its own: without the
                      // stretch each drew at zero and the bar showed empty.
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, u) in uses.indexed)
                          Expanded(
                            flex: u.tokens,
                            child: ColoredBox(
                              color: p.accent.withValues(alpha: shade(i)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: MTSpace.sm),
              Wrap(
                spacing: MTSpace.lg,
                runSpacing: MTSpace.xxs,
                children: [
                  for (final (i, u) in uses.indexed)
                    _Key(
                      label:
                          '${taskName(l, u.task)} '
                          '${mtLtrRun('${(u.tokens * 100 / total).round()}%')}',
                      color: p.accent.withValues(alpha: shade(i)),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One feature in the legend: its shade, its name and its share.
class _Key extends StatelessWidget {
  const _Key({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: MTSpace.sm,
          height: MTSpace.sm,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(MTCorners.desktop.box),
          ),
        ),
        const SizedBox(width: MTSpace.xxs),
        Flexible(
          child: Text(label, style: text.labelMedium?.copyWith(color: p.ink2)),
        ),
      ],
    );
  }
}
