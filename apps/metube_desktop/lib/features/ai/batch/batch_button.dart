import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/batch_jobs.dart';
import '../../../data/ai/batch_plan.dart';
import '../../../data/ai/card_data.dart';
import '../../../data/ai/translate_data.dart';
import '../../../shell/context_menu.dart';
import '../../../shell/pill.dart';
import '../../../shell/player_controls.dart';
import '../../clip/translate_dialogs.dart';
import 'batch_dialog.dart';

/// "AI work" in the library's heading and on a list's page: summarise or
/// translate every clip of the library, the open folder or the list. Not
/// shown before a provider is set up: it would only say "add a provider"
/// to someone who never asked for AI.
class BatchButton extends ConsumerWidget {
  const BatchButton({
    super.key,
    required this.where,
    required this.clips,
    this.pill = false,
  });

  final BatchWhere where;
  final List<LibraryItem> clips;

  /// A pill among a list's actions, rather than a glyph in a toolbar.
  final bool pill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(cardProviderProvider) != null;
    final translate = ref.watch(translateModelProvider) != null;
    if (!summary && !translate) return const SizedBox.shrink();
    final l = context.mtl;
    Future<void> open(BuildContext context) async {
      final box = context.findRenderObject()! as RenderBox;
      final at = box.localToGlobal(box.size.bottomCenter(Offset.zero));
      final task = await showEmberMenu<BatchTask>(context, at, [
        if (summary)
          EmberMenuEntry(BatchTask.summary, MTIcons.summary, l.batchSummarise),
        if (translate)
          EmberMenuEntry(
            BatchTask.translation,
            MTIcons.translate,
            l.batchTranslate,
          ),
      ]);
      if (task == null || !context.mounted) return;
      await runBatchFlow(context, ref, task, where, clips);
    }

    return Builder(
      builder: (context) => pill
          ? EmberPill(
              label: l.batchMenu,
              icon: MTIcons.summary,
              selected: false,
              opensMenu: true,
              onTap: () => unawaited(open(context)),
            )
          : EmberPlayerControl(
              icon: MTIcons.summary,
              label: l.batchMenu,
              onTap: () => unawaited(open(context)),
            ),
    );
  }
}

/// The language for a translation, then the dialog with its count and
/// cost, then the batch, whole or its first five.
Future<void> runBatchFlow(
  BuildContext context,
  WidgetRef ref,
  BatchTask task,
  BatchWhere where,
  List<LibraryItem> clips,
) async {
  String? to;
  if (task == BatchTask.translation) {
    to = await pickTranslationLanguage(context, translationLanguages);
    if (to == null || !context.mounted) return;
  }
  final plan = await ref
      .read(batchJobsProvider.notifier)
      .plan(task, clips, where: where, to: to);
  if (plan == null || !context.mounted) return;
  final answer = await askBatch(context, plan);
  if (answer.start == BatchStart.cancel) return;
  await ref
      .read(batchJobsProvider.notifier)
      .start(answer.plan, trial: answer.start == BatchStart.trial);
}
