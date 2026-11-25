import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/auto_tags_data.dart';
import '../../../data/ai/batch_jobs.dart';
import '../../../data/ai/batch_plan.dart';
import '../../../data/ai/card_data.dart';
import '../../../data/ai/folder_rules.dart';
import '../../../data/ai/translate_data.dart';
import '../../../shell/context_menu.dart';
import '../../../shell/pill.dart';
import '../../../shell/player_controls.dart';
import '../../clip/translate_dialogs.dart';
import 'batch_dialog.dart';
import 'retag_dialog.dart';
import 'rule_dialog.dart';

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
    final tags = ref.watch(autoTagModelProvider) != null;
    if (!summary && !translate && !tags) return const SizedBox.shrink();
    final tagsOn = ref.watch(autoTagsOnProvider).valueOrNull ?? false;
    final l = context.mtl;
    Future<void> open(BuildContext context) async {
      final box = context.findRenderObject()! as RenderBox;
      final at = box.localToGlobal(box.size.bottomCenter(Offset.zero));
      // A folder's own rule, under its batches: on with a check, and said
      // when it has spent its cap for the month.
      final folder = summary ? folderOfScope(where.scope) : null;
      final rule = folder == null
          ? null
          : (await ref.read(folderRulesProvider.future))[folder];
      final capped =
          rule != null &&
          await ref.read(folderRulesProvider.notifier).spent(folder!) >=
              rule.cap;
      if (!context.mounted) return;
      final choice = await showEmberMenu<_Choice>(context, at, [
        if (summary)
          EmberMenuEntry(_Choice.summarise, MTIcons.summary, l.batchSummarise),
        if (tags)
          EmberMenuEntry(
            _Choice.retag,
            MTIcons.tags,
            l.batchRetag,
            enabled: tagsOn,
            note: tagsOn ? null : l.batchRetagOff,
          ),
        if (translate)
          EmberMenuEntry(
            _Choice.translate,
            MTIcons.translate,
            l.batchTranslate,
          ),
        if (folder != null) ...[
          const EmberMenuEntry.divider(),
          EmberMenuEntry(
            _Choice.rule,
            rule == null ? null : MTIcons.check,
            l.batchRuleMenu,
            note: capped ? l.batchRuleCapped : null,
          ),
        ],
      ]);
      if (choice == null || !context.mounted) return;
      await switch (choice) {
        _Choice.summarise => runBatchFlow(
          context,
          ref,
          BatchTask.summary,
          where,
          clips,
        ),
        _Choice.translate => runBatchFlow(
          context,
          ref,
          BatchTask.translation,
          where,
          clips,
        ),
        _Choice.retag => runRetagFlow(context, ref, where, clips),
        _Choice.rule => toggleFolderRule(context, ref, where, clips),
      };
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

enum _Choice { summarise, retag, translate, rule }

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
