import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/provider_data.dart';
import '../setting_line.dart';

/// Whether long AI work tells its end, read with the page.
final aiNoticesOnProvider = FutureProvider<bool>(
  (ref) => ref.watch(aiProviderStoreProvider).noticesOn(),
);

/// "Processing notifications": on until turned off, since the rule that
/// decides keeps them for long work while the window is away. The same as
/// Super's.
class AiNoticesLine extends ConsumerWidget {
  const AiNoticesLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    return SwitchLine(
      title: l.aiNoticesTitle,
      searchId: 'ai.notices',
      hint: l.aiNoticesHint,
      value: ref.watch(aiNoticesOnProvider).valueOrNull ?? true,
      onChanged: (on) => unawaited(() async {
        await ref.read(aiProviderStoreProvider).setNoticesOn(on);
        ref.invalidate(aiNoticesOnProvider);
      }()),
    );
  }
}
