import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'provider_data.dart';
import 'provider_limits.dart';
import 'provider_parts.dart';

/// This month on this phone, and the cap.
class ProviderUsage extends ConsumerWidget {
  const ProviderUsage({super.key, required this.state, required this.onCap});

  final AiProviderState state;
  final Future<void> Function(int? current) onCap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final local = state.settings!.local;
    final month = ref.watch(aiUsageProvider).valueOrNull;
    final total = month?.total.tokens ?? 0;
    final cap = state.budget.tokens;
    final used = month == null
        ? null
        : AiLedger.used(month, state.budget, state.prices);
    final amount = month == null
        ? null
        : AiLedger.amountOf(month, state.prices);
    final hint = local
        ? l.aiProviderUsageLocal
        : amount != null && total > 0
        ? l.aiProviderUsageAmount(mtLtrRun('\$${amount.toStringAsFixed(2)}'))
        : null;
    return ProviderCard(
      title: l.aiProviderSectionUsage,
      children: [
        // The month, its bar and its warning read as one entry: the card
        // draws a divider between children, and one between a figure and
        // its own bar split them (two in a row while the warning was empty).
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MTSettingFlash(
              id: 'ai.month',
              child: ProviderRow(
                title: l.aiProviderThisMonthPhone,
                value: cap != null && !local
                    ? l.aiProviderUsedOfCap(
                        groupedTokens(total),
                        groupedTokens(cap),
                      )
                    : l.aiProviderUsedTokens(groupedTokens(total)),
                hint: hint,
              ),
            ),
            if (used != null && !local) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  MTSpace.md,
                  0,
                  MTSpace.md,
                  MTSpace.sm,
                ),
                child: MTProgressBar(value: used.clamp(0, 1).toDouble()),
              ),
              CapWarning(used: used, cap: cap, onRaise: () => onCap(cap)),
            ],
          ],
        ),
        if (!local)
          MTSettingFlash(
            id: 'ai.cap',
            child: ProviderRow(
              title: l.aiProviderCap,
              value: cap == null
                  ? l.aiProviderCapNone
                  : l.aiProviderUsedTokens(groupedTokens(cap)),
              hint: l.aiProviderCapHint,
              onTap: () => unawaited(onCap(cap)),
            ),
          ),
        const AiNoticesRow(),
      ],
    );
  }
}
