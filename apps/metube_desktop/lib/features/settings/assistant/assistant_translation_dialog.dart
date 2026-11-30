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

/// Lines shown before "not shown here": enough to judge the translation
/// by, few enough for the dialog to stay a dialog.
const _shownLines = 12;

/// A translation request opened from its row: its first lines as they
/// would be kept, on the clip's times, before anything is saved. One that
/// would change an earlier translation by an assistant says so.
Future<void> showTranslationRequestDialog(
  BuildContext context,
  PendingSave save,
) => showEmberDialog<void>(
  context: context,
  builder: (_) => _TranslationDialog(save: save),
);

class _TranslationDialog extends ConsumerWidget {
  const _TranslationDialog({required this.save});

  final PendingSave save;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final check = save.translation!;
    final kept = check.transcript;
    final existing = check.existing;
    final item = save.items.single;
    final ambient = Directionality.of(context);
    final (direction, align) = mtForeignLine(context, item.title);
    final first = save.request.translation!.lines.first.at;
    final lines = [
      for (final s in kept.segments)
        if (s.start.inSeconds >= first) s,
    ].take(_shownLines).toList();
    void decline() {
      unawaited(ref.read(pendingSavesProvider.notifier).decline(save.id));
      Navigator.of(context).pop();
    }

    Future<void> accept() async {
      final navigator = Navigator.of(context);
      await acceptSave(context, ref, save);
      navigator.pop();
    }

    return AlertDialog(
      title: Text(l.desktopAssistantSaveTranslationTitle),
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
                mtMetaLine([pendingLine(l, save), pendingWho(context, save)]),
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
              const SizedBox(height: MTSpace.md),
              for (final s in lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: MTSpace.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mtFormatDuration(s.start),
                        textDirection: TextDirection.ltr,
                        style: text.labelSmall?.tabular.copyWith(color: p.ink3),
                      ),
                      const SizedBox(width: MTSpace.sm),
                      Expanded(
                        child: Text(
                          s.text,
                          textDirection: mtTextDirectionOf(s.text, ambient),
                          style: text.bodyMedium?.copyWith(color: p.ink),
                        ),
                      ),
                    ],
                  ),
                ),
              if (check.lines > lines.length)
                Text(
                  l.desktopAssistantSaveTranslationMore(
                    westernDigits('${check.lines - lines.length}'),
                  ),
                  style: text.labelSmall?.copyWith(color: p.ink3),
                ),
              const SizedBox(height: MTSpace.md),
              Text(
                l.desktopAssistantSaveTranslationNote,
                style: text.bodySmall?.copyWith(color: p.ink2),
              ),
              if (existing != null) ...[
                const SizedBox(height: MTSpace.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MTIcon(MTIcons.alert, size: 16, color: p.ink2),
                    const SizedBox(width: MTSpace.xs),
                    Expanded(
                      child: Text(
                        l.desktopAssistantSaveTranslationWarn(
                          _day(context, existing.fetchedAt),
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
        FilledButton(
          onPressed: () => unawaited(accept()),
          child: Text(l.desktopAssistantSaveButton),
        ),
      ],
    );
  }
}

/// A day as a transcript's own foot writes it.
String _day(BuildContext context, DateTime at) {
  final local = at.toLocal();
  final loc = MaterialLocalizations.of(context);
  return westernDigits(
    local.year == DateTime.now().year
        ? loc.formatShortMonthDay(local)
        : loc.formatShortDate(local),
  );
}
