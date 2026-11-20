import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'provider_data.dart';
import 'provider_parts.dart';

Future<void> openKeysPage(Uri page) =>
    launchUrl(page, mode: LaunchMode.externalApplication);

/// "Delete the key?": deleting here does not cancel it at the provider.
Future<bool> confirmDeleteKey(BuildContext context, AiTemplate t) async {
  final l = context.mtl;
  final page = t.keysPage;
  return await showMTDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.aiDeleteKeyTitle),
          content: Text('${l.aiDeleteKeyBody}\n\n${l.aiDeleteKeyNote}'),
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

/// One text field in a dialog, its value returned; null when cancelled.
Future<String?> askText(
  BuildContext context, {
  required String title,
  String? label,
  String? note,
  String? initial,
  bool secret = false,
  bool digits = false,
  String? clearLabel,
}) => showMTDialog<String>(
  context: context,
  builder: (_) => _TextDialog(
    title: title,
    label: label,
    note: note,
    initial: initial,
    secret: secret,
    digits: digits,
    clearLabel: clearLabel,
  ),
);

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    this.label,
    this.note,
    this.initial,
    this.secret = false,
    this.digits = false,
    this.clearLabel,
  });

  final String title;
  final String? label;
  final String? note;
  final String? initial;
  final bool secret;
  final bool digits;
  final String? clearLabel;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _value = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.secret)
            KeyField(controller: _value, hint: widget.label)
          else
            TextField(
              controller: _value,
              autofocus: true,
              textDirection: TextDirection.ltr,
              keyboardType: widget.digits ? TextInputType.number : null,
              inputFormatters: [
                if (widget.digits) FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: InputDecoration(labelText: widget.label),
            ),
          if (widget.note case final n?)
            Padding(
              padding: const EdgeInsets.only(top: MTSpace.sm),
              child: Text(
                n,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: p.ink3),
              ),
            ),
        ],
      ),
      actions: [
        if (widget.clearLabel case final c?)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            child: Text(c),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_value.text.trim()),
          child: Text(l.aiSave),
        ),
      ],
    );
  }
}

/// A model from those the provider lists; typed when it lists none or
/// the list cannot be read.
Future<String?> pickModel(
  BuildContext context,
  WidgetRef ref, {
  String? current,
}) async {
  final l = context.mtl;
  List<AiModel> listed;
  try {
    listed = await ref.read(aiModelsProvider.future);
  } on AiFailure {
    listed = const [];
  }
  if (!context.mounted) return null;
  if (listed.isEmpty) {
    return askText(
      context,
      title: l.aiModelPickerTitle,
      label: l.aiWizardTypeModel,
      note: l.aiModelPickerEmpty,
      initial: current,
    );
  }
  return showMTDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.aiModelPickerTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final m in listed)
              ListTile(
                selected: m.id == current,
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
      ],
    ),
  );
}

/// The sends made from this phone, newest first, without their content.
Future<void> showSentLog(BuildContext context) =>
    showMTDialog<void>(context: context, builder: (_) => const _SentDialog());

class _SentDialog extends ConsumerWidget {
  const _SentDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final sent = ref.watch(aiSentProvider).valueOrNull ?? const <AiSent>[];
    String task(String name) => switch (AiTask.values.asNameMap()[name]) {
      final t? => taskName(l, t),
      null => name,
    };
    return AlertDialog(
      title: Text(l.aiProviderSentLog),
      content: SizedBox(
        width: double.maxFinite,
        child: sent.isEmpty
            ? Text(l.aiProviderSentEmpty)
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final s in sent)
                    ListTile(
                      dense: true,
                      title: Text(
                        l.aiProviderSentLine(task(s.task), s.input + s.output),
                      ),
                      subtitle: Text(
                        mtMetaLine([
                          s.host,
                          mtTimeAgo(context, s.at.toLocal()),
                        ]),
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.done),
        ),
      ],
    );
  }
}
