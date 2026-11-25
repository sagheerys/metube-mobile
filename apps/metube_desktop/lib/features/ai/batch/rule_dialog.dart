import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/batch_plan.dart';
import '../../../data/ai/card_data.dart';
import '../../../data/ai/folder_rules.dart';
import '../../../data/ai/provider_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../settings/provider/provider_pickers.dart';
import '../../settings/provider/provider_usage.dart';
import 'batch_dialog.dart';

/// The folder a "folder:" place names, with its subfolders' path.
String? folderOfScope(String scope) =>
    scope.startsWith('folder:') ? scope.substring('folder:'.length) : null;

/// The folder's "summarise every new clip": on through its dialog, off at
/// once with a click on the same line.
Future<void> toggleFolderRule(
  BuildContext context,
  WidgetRef ref,
  BatchWhere where,
  List<LibraryItem> clips,
) async {
  final folder = folderOfScope(where.scope);
  final model = ref.read(cardProviderProvider)?.model;
  if (folder == null || model == null) return;
  final rules = ref.read(folderRulesProvider.notifier);
  if ((await ref.read(folderRulesProvider.future)).containsKey(folder)) {
    await rules.turnOff(folder);
    return;
  }
  final perDay = await ref.read(aiProviderStoreProvider).autoPerDay();
  final month = DateTime.now().subtract(const Duration(days: 30));
  final recent = clips.where((c) => c.timestamp?.isAfter(month) ?? false);
  if (!context.mounted) return;
  final chosen = await showEmberDialog<({String model, int cap})>(
    context: context,
    builder: (_) => RuleDialog(
      where: where,
      model: model,
      perDay: perDay,
      recent: recent.length,
    ),
  );
  if (chosen == null) return;
  await rules.turnOn(folder, model: chosen.model, cap: chosen.cap);
}

class RuleDialog extends StatefulWidget {
  const RuleDialog({
    super.key,
    required this.where,
    required this.model,
    required this.perDay,
    required this.recent,
  });

  final BatchWhere where;
  final String model;

  /// The day's cap on automatic work; null for a provider at home.
  final int? perDay;

  /// Clips that came into the folder in the last thirty days.
  final int recent;

  @override
  State<RuleDialog> createState() => _RuleDialogState();
}

class _RuleDialogState extends State<RuleDialog> {
  late String _model = widget.model;
  int _cap = folderRuleDefaultCap;

  Future<void> _pickModel() async {
    final m = await pickModel(context, current: _model);
    if (m == null || m.isEmpty || !mounted) return;
    setState(() => _model = m);
  }

  Future<void> _editCap() async {
    final l = context.mtl;
    final n = await askTokens(
      context,
      title: l.batchRuleCap,
      field: l.aiCapField,
      current: _cap,
    );
    if (n == null || n <= 0 || !mounted) return;
    setState(() => _cap = n);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final perDay = widget.perDay;
    return AlertDialog(
      title: Text(l.batchRuleTitle(batchWhereName(l, widget.where))),
      content: SizedBox(
        width: EmberShellSize.smallDialog * 1.4,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BatchFact(l.batchRuleWhen, l.batchRuleWhenValue),
              BatchFact(l.batchCost, l.batchRuleCostValue(widget.recent)),
              BatchFact(
                l.batchRuleCap,
                '',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.batchRuleCapValue(groupedTokens(_cap)),
                            style: text.bodySmall,
                          ),
                        ),
                        MTLinkButton(
                          label: l.aiProviderEdit,
                          onPressed: () => unawaited(_editCap()),
                        ),
                      ],
                    ),
                    Text(
                      l.batchRuleCapNote,
                      style: text.bodySmall?.copyWith(color: p.ink3),
                    ),
                  ],
                ),
              ),
              if (perDay != null)
                BatchFact(l.batchRuleDay, l.batchRuleDayValue(perDay)),
              BatchFact(
                l.batchModel,
                '',
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BatchModelPill(
                    model: _model,
                    onTap: () => unawaited(_pickModel()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop((model: _model, cap: _cap)),
          child: Text(l.batchRuleGo),
        ),
      ],
    );
  }
}
