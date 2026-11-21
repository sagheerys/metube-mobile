import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/save_pending.dart';
import '../../../data/link/save_requests_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../stats/stats_page.dart' show westernDigits;
import 'assistant_accept.dart';
import 'assistant_save.dart';

/// A summary request opened from its row: the summary itself, as it would
/// be kept, before anything is saved. One that would stand in for the
/// clip's own says so, and offers "Keep the current one" beside "Replace".
Future<void> showSummaryRequestDialog(BuildContext context, PendingSave save) =>
    showEmberDialog<void>(
      context: context,
      builder: (_) => _SummaryDialog(save: save),
    );

class _SummaryDialog extends ConsumerWidget {
  const _SummaryDialog({required this.save});

  final PendingSave save;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final card = save.summary!.card;
    final existing = save.summary!.existing;
    final item = save.items.single;
    final ambient = Directionality.of(context);
    final (direction, align) = mtForeignLine(context, item.title);
    void decline() {
      unawaited(ref.read(pendingSavesProvider.notifier).decline(save.id));
      Navigator.of(context).pop();
    }

    Future<void> accept() async {
      final navigator = Navigator.of(context);
      await acceptSave(context, ref, save, replace: existing != null);
      navigator.pop();
    }

    return AlertDialog(
      title: Text(l.desktopAssistantSaveSummaryTitle),
      content: SizedBox(
        width: EmberShellSize.wideDialog * 0.75,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                textDirection: direction,
                textAlign: align,
                style: text.bodyMedium?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                pendingWho(context, save),
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
              const SizedBox(height: MTSpace.md),
              Text(
                card.summary,
                textDirection: mtTextDirectionOf(card.summary, ambient),
                style: text.bodyMedium?.copyWith(color: p.ink, height: 1.7),
              ),
              for (final point in card.points)
                Padding(
                  padding: const EdgeInsets.only(top: MTSpace.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Stamp(at: point.at),
                      const SizedBox(width: MTSpace.sm),
                      Expanded(
                        child: Text(
                          point.text,
                          textDirection: mtTextDirectionOf(point.text, ambient),
                          style: text.bodySmall?.copyWith(color: p.ink2),
                        ),
                      ),
                    ],
                  ),
                ),
              if (card.mentions.isNotEmpty) ...[
                const SizedBox(height: MTSpace.sm),
                Text(
                  '${l.aiSummaryMentions}: '
                  '${mtMetaLine([for (final m in card.mentions) mtName(m.name)])}',
                  style: text.labelSmall?.copyWith(color: p.ink3),
                ),
              ],
              if (existing != null) ...[
                const SizedBox(height: MTSpace.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MTIcon(MTIcons.alert, size: 16, color: p.ink2),
                    const SizedBox(width: MTSpace.xs),
                    Expanded(
                      child: Text(
                        l.desktopAssistantSaveSummaryWarn(
                          _day(context, existing.createdAt),
                        ),
                        style: text.bodySmall?.copyWith(color: p.ink2),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(onPressed: decline, child: Text(l.desktopAssistantDecline)),
        Wrap(
          spacing: MTSpace.sm,
          children: [
            if (existing != null)
              OutlinedButton(
                onPressed: decline,
                child: Text(l.desktopAssistantKeep),
              ),
            FilledButton(
              onPressed: save.busy ? null : () => unawaited(accept()),
              child: Text(
                existing != null
                    ? l.aiSummaryReplace
                    : l.desktopAssistantSaveButton,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A moment of the summary, as the card shows it; nothing to play here.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.at});

  final Duration at;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(MTCorners.desktop.chip),
        border: Border.all(color: p.line2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MTSpace.xs,
          vertical: MTSpace.xxs / 2,
        ),
        child: Text(
          mtFormatDuration(at),
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.labelSmall?.tabular
              .copyWith(color: p.ink2),
        ),
      ),
    );
  }
}

/// A day as the summary's own foot writes it.
String _day(BuildContext context, DateTime at) {
  final local = at.toLocal();
  final loc = MaterialLocalizations.of(context);
  return westernDigits(
    local.year == DateTime.now().year
        ? loc.formatShortMonthDay(local)
        : loc.formatShortDate(local),
  );
}
