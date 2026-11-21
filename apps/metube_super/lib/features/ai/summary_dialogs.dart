import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'card_data.dart';

/// The summary's paragraph changed by hand. Only the paragraph: the
/// points and mentions keep the moments the model found in the text.
Future<void> editSummary(
  BuildContext context,
  WidgetRef ref,
  Artifact artifact,
  ClipCard card,
) async {
  final l = context.mtl;
  final field = TextEditingController(text: card.summary);
  final next = await showMTDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l.aiSummaryEditTitle),
      content: TextField(
        controller: field,
        autofocus: true,
        minLines: 4,
        maxLines: 10,
        maxLength: 2000,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialog).pop(field.text),
          child: Text(l.aiSave),
        ),
      ],
    ),
  );
  field.dispose();
  final summary = next?.trim();
  if (summary == null || summary.isEmpty || summary == card.summary) return;
  await saveEditedCard(ref, artifact, card.copyWith(summary: summary));
}

/// Removes the clip's summary after asking.
Future<void> deleteSummary(
  BuildContext context,
  WidgetRef ref,
  String url,
) async {
  final l = context.mtl;
  final yes = await showMTConfirm(
    context,
    title: l.aiSummaryDeleteTitle,
    message: l.aiSummaryDeleteMessage,
    confirmLabel: l.delete,
    cancelLabel: l.cancel,
    destructive: true,
  );
  if (yes) await removeCard(ref, url);
}

/// Whether to write over a summary the user edited, asked before a new
/// one is requested.
Future<bool> confirmReplaceEdited(BuildContext context) {
  final l = context.mtl;
  return showMTConfirm(
    context,
    title: l.aiSummaryReplaceTitle,
    message: l.aiSummaryReplaceMessage,
    confirmLabel: l.aiSummaryReplace,
    cancelLabel: l.cancel,
  );
}

/// The line before a card is asked for, in thousands: "about 9 thousand
/// tokens" is what a reader weighs, not "9,412".
String costLine(MTLocalizations l, int tokens) => tokens < 1000
    ? l.aiSummaryCostUnder
    : l.aiSummaryCost((tokens / 1000).round());
