import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/references_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../stats/stats_page.dart' show westernDigits;
import 'assistant_shared_table.dart';

/// "View the shared card": the studied clips' numbers side by side, and
/// what they agree on, as the assistant got them. The cards are read
/// before the dialog opens, so it opens whole; a clip not studied yet
/// leaves its column empty, and the card fills in as they finish.
Future<void> showSharedCardDialog(
  BuildContext context,
  PrepareFiles files,
  StyleReferences references,
  List<String> titles,
) async {
  final cards = await referenceCards(files, references);
  if (!context.mounted) return;
  await showEmberDialog<void>(
    context: context,
    builder: (_) =>
        SharedCardDialog(references: references, cards: cards, titles: titles),
  );
}

class SharedCardDialog extends StatelessWidget {
  const SharedCardDialog({
    super.key,
    required this.references,
    required this.cards,
    required this.titles,
  });

  final StyleReferences references;

  /// In the request's order; null for a clip not studied yet.
  final List<StyleCard?> cards;
  final List<String> titles;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final numbers = [
      for (final c in cards) c == null ? null : StyleNumbers.of(c),
    ];
    final ready = numbers.whereType<StyleNumbers>().toList();
    final shared = ready.length >= ReferenceLimits.least
        ? SharedStyle.of(ready)
        : null;
    final waiting = [
      for (var i = 0; i < numbers.length; i++)
        if (numbers[i] == null) westernDigits('${i + 1}'),
    ];
    final small = text.labelSmall?.copyWith(color: p.ink3);
    return AlertDialog(
      title: Text(l.desktopSharedCardTitle),
      content: SizedBox(
        // A table of up to seven columns: as wide as the window lets it,
        // where the other dialogs keep to reading width.
        width: EmberShellSize.wideDialog * 1.25,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                references.tag != null
                    ? l.desktopAssistantReferencesTag(references.tag!)
                    : l.desktopAssistantReferencesList,
                style: text.bodyMedium?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: MTSpace.xxs),
              Text(l.desktopSharedCardLead, style: small),
              const SizedBox(height: MTSpace.md),
              // Seven columns do not fit a narrow window at a large text
              // size; the table scrolls sideways rather than overflow.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SharedTable(numbers: numbers, shared: shared),
              ),
              // Right under the table, which it explains: below the names
              // it fell out of sight in a small window.
              if (waiting.isNotEmpty) ...[
                const SizedBox(height: MTSpace.xs),
                Text(
                  l.desktopSharedCardNotReady(mtMetaLine(waiting)),
                  style: small,
                ),
              ],
              const SizedBox(height: MTSpace.md),
              for (final (i, title) in titles.indexed)
                _Numbered(number: i + 1, title: title),
              const SizedBox(height: MTSpace.sm),
              Text(l.desktopSharedCardNote, style: small),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

class _Numbered extends StatelessWidget {
  const _Numbered({required this.number, required this.title});

  final int number;
  final String title;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final (direction, align) = mtForeignLine(context, title);
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MTSpace.lg,
            child: Text(
              westernDigits('$number'),
              style: text.labelSmall?.copyWith(
                color: p.ink3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: direction,
              textAlign: align,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          ),
        ],
      ),
    );
  }
}
