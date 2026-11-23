import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../shell/ember_dialog.dart';
import '../../shell/shell_metrics.dart';

/// A length's name: "Short", "Medium", "Detailed".
String cardLengthName(MTLocalizations l, CardLength length) => switch (length) {
  CardLength.short => l.aiSummaryLengthShort,
  CardLength.medium => l.aiSummaryLengthMedium,
  CardLength.long => l.aiSummaryLengthLong,
};

/// What a length asks for, in sentences and points.
String cardLengthHint(MTLocalizations l, CardLength length) => switch (length) {
  CardLength.short => l.aiSummaryLengthShortHint,
  CardLength.medium => l.aiSummaryLengthMediumHint,
  CardLength.long => l.aiSummaryLengthLongHint,
};

/// "Summary length": the three, [current] ticked, each with what it asks
/// for; [note] under them when choosing makes something happen. Null when
/// closed.
Future<CardLength?> pickCardLength(
  BuildContext context,
  CardLength current, {
  String? note,
}) => showEmberDialog<CardLength>(
  context: context,
  builder: (context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(l.aiSummaryLengthTitle),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final length in CardLength.values)
              ListTile(
                dense: true,
                title: Text(cardLengthName(l, length)),
                subtitle: Text(cardLengthHint(l, length)),
                trailing: length == current
                    ? MTIcon(MTIcons.check, color: p.accent)
                    : null,
                onTap: () => Navigator.of(context).pop(length),
              ),
            if (note != null) ...[
              const SizedBox(height: MTSpace.sm),
              Text(note, style: text.bodySmall?.copyWith(color: p.ink2)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
      ],
    );
  },
);

/// "The instructions sent": what a card was asked with, word for word,
/// to read or copy. The rules are English and read left to right in
/// either interface language.
Future<void> showCardInstructions(
  BuildContext context,
  String instructions,
) => showEmberDialog<void>(
  context: context,
  builder: (context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(l.aiSummaryInstructionsTitle),
      content: SizedBox(
        width: EmberShellSize.smallDialog * 1.6,
        height: EmberShellSize.smallDialog,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.aiSummaryInstructionsNote,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
            const SizedBox(height: MTSpace.sm),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(MTSpace.sm),
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(MTCorners.desktop.chip),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    instructions,
                    textDirection: TextDirection.ltr,
                    style: text.bodySmall?.copyWith(color: p.ink, height: 1.6),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: instructions));
            showMTSnack(context, l.aiSummaryInstructionsCopied);
          },
          child: Text(l.aiSummaryCopyInstructions),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.done),
        ),
      ],
    );
  },
);
