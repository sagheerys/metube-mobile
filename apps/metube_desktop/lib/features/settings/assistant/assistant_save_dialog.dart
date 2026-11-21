import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart' show LibraryItem;
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/save_pending.dart';
import '../../../data/link/save_requests_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../palette/palette_rows.dart' show PaletteCover;
import 'assistant_accept.dart';
import 'assistant_save.dart';

/// A request opened from its row: the clips themselves, each with a tick
/// the user can take off, before anything is saved. "Decline" sits apart
/// from the button that saves.
Future<void> showSaveRequestDialog(BuildContext context, PendingSave save) =>
    showEmberDialog<void>(
      context: context,
      builder: (_) => _SaveDialog(save: save),
    );

class _SaveDialog extends ConsumerStatefulWidget {
  const _SaveDialog({required this.save});

  final PendingSave save;

  @override
  ConsumerState<_SaveDialog> createState() => _SaveDialogState();
}

class _SaveDialogState extends ConsumerState<_SaveDialog> {
  late final Set<String> _ticked = {
    for (final i in widget.save.adds) i.canonicalUrl,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final s = widget.save;
    final adding = s.playlist != null;
    final count = _ticked.length;
    final note = s.isTag
        ? (s.tagExists ? null : l.desktopAssistantSaveNewTagNote)
        : (adding ? null : l.desktopAssistantSaveNewListNote);
    return AlertDialog(
      title: Text(
        s.isTag
            ? l.desktopAssistantSaveTagTitle
            : adding
            ? l.desktopAssistantSaveAddTitle
            : l.desktopAssistantSaveListTitle,
      ),
      content: SizedBox(
        width: EmberShellSize.wideDialog * 0.75,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pendingWho(context, s),
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
              const SizedBox(height: MTSpace.sm),
              _NameChip(
                icon: s.isTag ? MTIcons.tags : MTIcons.queue,
                name: s.request.name,
              ),
              if (note != null) ...[
                const SizedBox(height: MTSpace.xs),
                Text(note, style: text.labelSmall?.copyWith(color: p.ink3)),
              ],
              const SizedBox(height: MTSpace.sm),
              for (final item in s.items)
                _ClipLine(
                  item: item,
                  already: s.already.contains(item.canonicalUrl)
                      ? (s.isTag
                            ? l.desktopAssistantSaveHasTag
                            : l.desktopAssistantSaveInList)
                      : null,
                  ticked: _ticked.contains(item.canonicalUrl),
                  onChanged: (on) => setState(
                    () => on
                        ? _ticked.add(item.canonicalUrl)
                        : _ticked.remove(item.canonicalUrl),
                  ),
                ),
              const SizedBox(height: MTSpace.sm),
              Text(
                s.isTag
                    ? l.desktopAssistantSaveTagCount(count, s.adds.length)
                    : adding
                    ? l.desktopAssistantSaveAddCount(count)
                    : l.desktopAssistantSaveListCount(count),
                style: text.bodySmall?.copyWith(color: p.ink2),
              ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () {
            unawaited(ref.read(pendingSavesProvider.notifier).decline(s.id));
            Navigator.of(context).pop();
          },
          child: Text(l.desktopAssistantDecline),
        ),
        FilledButton(
          onPressed: count == 0
              ? null
              : () async {
                  final navigator = Navigator.of(context);
                  await acceptSave(context, ref, s, only: {..._ticked});
                  navigator.pop();
                },
          child: Text(
            adding
                ? l.desktopAssistantSaveAddButton
                : l.desktopAssistantSaveButton,
          ),
        ),
      ],
    );
  }
}

class _NameChip extends StatelessWidget {
  const _NameChip({required this.icon, required this.name});

  final MTIconData icon;
  final String name;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(MTCorners.desktop.chip),
        border: Border.all(color: p.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MTSpace.sm,
          vertical: MTSpace.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MTIcon(icon, size: 14, color: p.ink3),
            const SizedBox(width: MTSpace.xs),
            Flexible(
              child: Text(
                name,
                textDirection: mtTextDirectionOf(
                  name,
                  Directionality.of(context),
                ),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: p.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One clip of the request: a tick, its cover, its title and channel, or
/// faded with why it is not added.
class _ClipLine extends StatelessWidget {
  const _ClipLine({
    required this.item,
    required this.already,
    required this.ticked,
    required this.onChanged,
  });

  final LibraryItem item;
  final String? already;
  final bool ticked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final (direction, align) = mtForeignLine(context, item.title);
    final line = Row(
      children: [
        SizedBox(
          width: 40,
          child: already == null
              ? Checkbox(
                  value: ticked,
                  onChanged: (on) => onChanged(on ?? false),
                )
              : null,
        ),
        PaletteCover(item: item),
        const SizedBox(width: MTSpace.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: direction,
                textAlign: align,
                style: text.bodyMedium?.copyWith(color: p.ink),
              ),
              Text(
                already ??
                    mtMetaLine([
                      item.uploader,
                      if (item.duration case final d?) mtFormatDuration(d),
                    ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xxs),
      child: already == null ? line : Opacity(opacity: 0.55, child: line),
    );
  }
}
