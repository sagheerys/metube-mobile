import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/provider_data.dart';
import '../../../router.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';

/// Chooses a model from those the provider lists, or a typed name when it
/// lists none.
Future<String?> pickModel(BuildContext context, {String? current}) =>
    showEmberDialog<String>(
      context: context,
      builder: (_) => _ModelDialog(current: current),
    );

class _ModelDialog extends ConsumerStatefulWidget {
  const _ModelDialog({this.current});

  final String? current;

  @override
  ConsumerState<_ModelDialog> createState() => _ModelDialogState();
}

class _ModelDialogState extends ConsumerState<_ModelDialog> {
  late final _typed = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final models = ref.watch(aiModelsProvider);
    final listed = models.valueOrNull ?? const <AiModel>[];
    return AlertDialog(
      title: Text(l.aiModelPickerTitle),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        height: listed.isEmpty ? null : 320,
        child: models.isLoading
            ? const Center(child: MTSpinner())
            : listed.isEmpty
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.aiModelPickerEmpty),
                  const SizedBox(height: MTSpace.sm),
                  TextField(
                    controller: _typed,
                    autofocus: true,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(hintText: l.aiWizardTypeModel),
                    onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
                  ),
                ],
              )
            : ListView(
                children: [
                  for (final m in listed)
                    ListTile(
                      dense: true,
                      selected: m.id == widget.current,
                      selectedColor: p.accentInk,
                      title: Text(m.id, textDirection: TextDirection.ltr),
                      onTap: () => Navigator.of(context).pop(m.id),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        if (listed.isEmpty && !models.isLoading)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_typed.text.trim()),
            child: Text(l.aiSave),
          ),
      ],
    );
  }
}

/// Asks for a whole number of tokens (the context, the cap). Null when
/// cancelled; zero when [clearLabel] was chosen.
Future<int?> askTokens(
  BuildContext context, {
  required String title,
  required String field,
  int? current,
  String? clearLabel,
}) => showEmberDialog<int>(
  context: context,
  builder: (_) => _TokensDialog(
    title: title,
    field: field,
    current: current,
    clearLabel: clearLabel,
  ),
);

class _TokensDialog extends StatefulWidget {
  const _TokensDialog({
    required this.title,
    required this.field,
    this.current,
    this.clearLabel,
  });

  final String title;
  final String field;
  final int? current;
  final String? clearLabel;

  @override
  State<_TokensDialog> createState() => _TokensDialogState();
}

class _TokensDialogState extends State<_TokensDialog> {
  late final _value = TextEditingController(text: widget.current?.toString());

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _save() {
    final n = int.tryParse(_value.text.replaceAll(RegExp(r'[\s,.]'), ''));
    if (n != null && n > 0) Navigator.of(context).pop(n);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        child: TextField(
          controller: _value,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: widget.field),
          onSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        if (widget.clearLabel case final clear?)
          TextButton(
            onPressed: () => Navigator.of(context).pop(0),
            child: Text(clear),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.aiSave)),
      ],
    );
  }
}

/// The page a feature's line on the provider page opens.
EmberSettingsPane featurePageOf(AiTask task) => switch (task) {
  AiTask.tags => EmberSettingsPane.autoTags,
  AiTask.translation => EmberSettingsPane.translation,
  AiTask.summary => EmberSettingsPane.summary,
  AiTask.questions => EmberSettingsPane.questions,
};
