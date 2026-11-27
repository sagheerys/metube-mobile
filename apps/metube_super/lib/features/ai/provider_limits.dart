import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import 'provider_data.dart';
import 'provider_dialogs.dart';
import 'provider_parts.dart';

/// How near the month is to its cap, under its bar: a line from 80%, and
/// at the cap a box that says nothing more is sent, with the way to raise
/// it. The same as Ember's.
class CapWarning extends StatelessWidget {
  const CapWarning({
    super.key,
    required this.used,
    required this.cap,
    required this.onRaise,
  });

  /// The share of the cap spent; 1 or more at the cap.
  final double used;
  final int? cap;
  final Future<void> Function() onRaise;

  /// Where the line starts, as a share of the cap.
  static const near = 0.8;

  @override
  Widget build(BuildContext context) {
    if (used < near) return const SizedBox.shrink();
    final l = context.mtl;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MTSpace.md,
        MTSpace.sm,
        MTSpace.md,
        MTSpace.sm,
      ),
      child: used >= 1
          ? MTWarningBox(
              message: l.aiCapReached(groupedTokens(cap ?? 0)),
              actionLabel: l.aiCapRaise,
              onAction: () => unawaited(onRaise()),
            )
          : Text(
              l.aiCapNear((used * 100).floor()),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: MTThemeX.of(context).palette.accent),
            ),
    );
  }
}

/// How many automatic jobs may start in a day, read with the page.
final aiAutoPerDayProvider = FutureProvider<int?>((ref) {
  ref.watch(aiProviderStateProvider);
  return ref.watch(aiProviderStoreProvider).autoPerDay();
});

/// "Automatic work per day": the cap that keeps a subscription bringing in
/// hundreds of clips from spending without the user's knowing. Not shown
/// for a provider at home, which costs nothing. The same as Ember's.
class DailyCapCard extends ConsumerWidget {
  const DailyCapCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final perDay = ref.watch(aiAutoPerDayProvider).valueOrNull;
    if (perDay == null) return const SizedBox.shrink();
    return ProviderCard(
      children: [
        MTSettingFlash(
          id: 'ai.daily',
          child: ProviderRow(
            title: l.aiAutoPerDay,
            value: l.aiAutoPerDayValue(perDay),
            hint: l.aiAutoPerDayHint,
            onTap: () => unawaited(_edit(context, ref, perDay)),
          ),
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, int current) async {
    final l = context.mtl;
    final typed = await askText(
      context,
      title: l.aiAutoPerDay,
      label: l.aiAutoPerDayField,
      initial: '$current',
      digits: true,
    );
    final n = int.tryParse(typed ?? '');
    if (n == null || n <= 0) return;
    await ref.read(aiProviderStoreProvider).setAutoPerDay(n);
    ref.invalidate(aiAutoPerDayProvider);
  }
}

/// Whether long AI work tells its end, read with the page.
final aiNoticesOnProvider = FutureProvider<bool>(
  (ref) => ref.watch(aiProviderStoreProvider).noticesOn(),
);

/// "Processing notifications": on until turned off, since the rule that
/// decides keeps them for long work the user is away from. The same as
/// Ember's.
class AiNoticesRow extends ConsumerWidget {
  const AiNoticesRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final on = ref.watch(aiNoticesOnProvider).valueOrNull ?? true;
    Future<void> set(bool value) async {
      await ref.read(aiProviderStoreProvider).setNoticesOn(value);
      ref.invalidate(aiNoticesOnProvider);
    }

    return MTSettingFlash(
      id: 'ai.notices',
      child: ProviderRow(
        title: l.aiNoticesTitle,
        hint: l.aiNoticesHint,
        trailing: Switch(value: on, onChanged: (v) => unawaited(set(v))),
        onTap: () => unawaited(set(!on)),
      ),
    );
  }
}
