import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import 'provider_data.dart';
import 'provider_dialogs.dart';
import 'provider_parts.dart';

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
        ProviderRow(
          title: l.aiAutoPerDay,
          value: l.aiAutoPerDayValue(perDay),
          hint: l.aiAutoPerDayHint,
          actions: [
            MTLinkButton(
              label: l.aiProviderEdit,
              onPressed: () => unawaited(_edit(context, ref, perDay)),
            ),
          ],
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
