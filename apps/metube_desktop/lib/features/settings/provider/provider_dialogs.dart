import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';

/// Opens a provider's keys page in the browser.
Future<void> openKeysPage(Uri page) =>
    launchUrl(page, mode: LaunchMode.externalApplication);

/// "Delete the key?": says that this does not cancel it at the provider,
/// and opens the page where it is cancelled.
Future<bool> confirmDeleteKey(BuildContext context, AiTemplate t) async {
  final l = context.mtl;
  final page = t.keysPage;
  return await showEmberDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.aiDeleteKeyTitle),
          content: SizedBox(
            width: EmberShellSize.smallDialog,
            child: Text('${l.aiDeleteKeyBody}\n\n${l.aiDeleteKeyNote}'),
          ),
          actions: [
            if (page != null)
              TextButton(
                onPressed: () => unawaited(openKeysPage(page)),
                child: Text(l.aiWizardOpenKeys),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: MTThemeX.of(context).palette.err,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l.aiProviderDeleteKey),
            ),
          ],
        ),
      ) ??
      false;
}

/// "Changing the provider clears the saved key".
Future<bool> confirmChangeProvider(BuildContext context) {
  final l = context.mtl;
  return showMTConfirm(
    context,
    title: l.aiChangeProviderTitle,
    message: '${l.aiChangeProviderBody}\n\n${l.aiChangeProviderNote}',
    confirmLabel: l.aiProviderChange,
    cancelLabel: l.cancel,
  );
}

/// A secret field: masked, with no suggestions, no learning and no way to
/// show what was typed, as the plan's security review asks.
class KeyField extends StatelessWidget {
  const KeyField({
    super.key,
    required this.controller,
    this.hint,
    this.autofocus = false,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? hint;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    obscureText: true,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    keyboardType: TextInputType.visiblePassword,
    // No copying the key back out of the field.
    contextMenuBuilder: (context, state) => const SizedBox.shrink(),
    textDirection: TextDirection.ltr,
    decoration: InputDecoration(hintText: hint),
    onSubmitted: onSubmitted,
    onChanged: onChanged,
  );
}

/// Asks for a key to replace the saved one. Null when cancelled.
Future<AiSecret?> askKey(BuildContext context) => showEmberDialog<AiSecret>(
  context: context,
  builder: (_) => const _KeyDialog(),
);

class _KeyDialog extends StatefulWidget {
  const _KeyDialog();

  @override
  State<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends State<_KeyDialog> {
  final _key = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  void _save() {
    final k = AiSecret(_key.text);
    Navigator.of(context).pop(k.isEmpty ? null : k);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    return AlertDialog(
      title: Text(l.aiWizardKeyField),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KeyField(
              controller: _key,
              autofocus: true,
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: MTSpace.sm),
            Text(
              l.aiWizardKeyNoteComputer,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: MTThemeX.of(context).palette.ink3),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.aiSave)),
      ],
    );
  }
}
