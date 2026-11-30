import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';

import 'provider_data.dart';
import 'provider_sheets.dart';

/// "Choose another model" for [task], offered when a model refused to
/// answer: the model picker, and the choice kept as that feature's model.
/// True when another one was chosen, for the caller to ask again.
Future<bool> chooseOtherModel(
  BuildContext context,
  WidgetRef ref,
  AiTask task,
) async {
  final current = ref
      .read(aiProviderStateProvider)
      .valueOrNull
      ?.settings
      ?.modelFor(task);
  final chosen = await pickModel(context, ref, current: current);
  if (chosen == null || chosen.isEmpty || chosen == current) return false;
  await ref
      .read(aiProviderStateProvider.notifier)
      .change((s) => s.copyWith(models: {...s.models, task: chosen}));
  return true;
}
