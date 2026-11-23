import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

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

/// "Summary length" in a sheet: the three, [current] ticked, each with
/// what it asks for; [note] under them when choosing makes something
/// happen. Null when closed.
Future<CardLength?> pickCardLength(
  BuildContext context,
  CardLength current, {
  String? note,
}) => showMTSheet<CardLength>(
  context: context,
  useRootNavigator: true,
  builder: (sheet) {
    final l = sheet.mtl;
    final p = MTThemeX.of(sheet).palette;
    final text = Theme.of(sheet).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        MTSpace.xl,
        MTSpace.lg,
        MTSpace.xl,
        mtSheetBottomPad(sheet),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.aiSummaryLengthTitle, style: text.titleMedium),
          for (final length in CardLength.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(cardLengthName(l, length)),
              subtitle: Text(cardLengthHint(l, length)),
              trailing: length == current
                  ? MTIcon(MTIcons.check, color: p.accent)
                  : null,
              onTap: () => Navigator.of(sheet).pop(length),
            ),
          if (note != null)
            Text(note, style: text.bodySmall?.copyWith(color: p.ink2)),
        ],
      ),
    );
  },
);

/// "The instructions sent" in a sheet: what a card was asked with, word
/// for word, to read or copy. The rules are English and read left to
/// right in either interface language.
Future<void> showCardInstructions(BuildContext context, String instructions) =>
    showMTSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (sheet, scroll) {
          final l = sheet.mtl;
          final p = MTThemeX.of(sheet).palette;
          final text = Theme.of(sheet).textTheme;
          return ListView(
            controller: scroll,
            padding: EdgeInsets.fromLTRB(
              MTSpace.xl,
              MTSpace.lg,
              MTSpace.xl,
              mtSheetBottomPad(sheet),
            ),
            children: [
              Text(l.aiSummaryInstructionsTitle, style: text.titleMedium),
              const SizedBox(height: MTSpace.xs),
              Text(
                l.aiSummaryInstructionsNote,
                style: text.bodySmall?.copyWith(color: p.ink2),
              ),
              const SizedBox(height: MTSpace.md),
              Container(
                padding: const EdgeInsets.all(MTSpace.md),
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(MTRadius.chip),
                ),
                child: SelectableText(
                  instructions,
                  textDirection: TextDirection.ltr,
                  style: text.bodySmall?.copyWith(color: p.ink, height: 1.6),
                ),
              ),
              const SizedBox(height: MTSpace.md),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: instructions));
                    showMTSnack(sheet, l.aiSummaryInstructionsCopied);
                  },
                  child: Text(l.aiSummaryCopyInstructions),
                ),
              ),
            ],
          );
        },
      ),
    );
