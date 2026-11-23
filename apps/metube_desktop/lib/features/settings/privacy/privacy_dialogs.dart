import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/privacy_data.dart';
import '../../../data/library_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';

/// How many clips of [items] the [list] sets aside.
int privateCount(Iterable<LibraryItem> items, PrivateList list) =>
    items.where((i) => list.covers(folder: i.topFolder, tags: i.tags)).length;

/// The private folders and tags, chosen together; the count of clips set
/// aside follows every tick, and the choice is saved with "Save".
Future<void> pickPrivate(BuildContext context) =>
    showEmberDialog<void>(context: context, builder: (_) => const _Picker());

class _Picker extends ConsumerStatefulWidget {
  const _Picker();

  @override
  ConsumerState<_Picker> createState() => _PickerState();
}

class _PickerState extends ConsumerState<_Picker> {
  late final PrivateList _start =
      ref.read(aiPrivateProvider).valueOrNull ?? PrivateList.empty;
  late Set<String> _folders = {..._start.folders};
  late Set<String> _tags = {..._start.tags};

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
    final folders = _counts(items.map((i) => i.topFolder).nonNulls);
    final tags = _counts(items.expand((i) => i.tags));
    final picked = PrivateList(folders: _folders, tags: _tags);

    Widget column(
      String title,
      MTIconData icon,
      List<(String, int)> names,
      Set<String> chosen,
      void Function(Set<String>) set,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: text.labelMedium?.copyWith(color: p.ink3)),
        const SizedBox(height: MTSpace.xs),
        for (final (name, count) in names)
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: chosen.contains(name),
            secondary: Text(
              '$count',
              style: text.labelSmall?.copyWith(color: p.ink3),
            ),
            title: Row(
              children: [
                MTIcon(icon, size: 14, color: p.ink3),
                const SizedBox(width: MTSpace.xs),
                Flexible(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    textDirection: mtTextDirectionOf(
                      name,
                      Directionality.of(context),
                    ),
                    style: text.bodySmall?.copyWith(color: p.ink),
                  ),
                ),
              ],
            ),
            onChanged: (on) => setState(
              () => set(
                on == true ? {...chosen, name} : ({...chosen}..remove(name)),
              ),
            ),
          ),
      ],
    );

    return AlertDialog(
      title: Text(l.aiPrivateTitle),
      content: SizedBox(
        width: EmberShellSize.wideDialog * 0.75,
        child: folders.isEmpty && tags.isEmpty
            ? Text(l.aiPrivateEmptyLibrary)
            : SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: column(
                        l.aiPrivateFolders,
                        MTIcons.folder,
                        folders,
                        _folders,
                        (f) => _folders = f,
                      ),
                    ),
                    const SizedBox(width: MTSpace.lg),
                    Expanded(
                      child: column(
                        l.aiPrivateTags,
                        MTIcons.tags,
                        tags,
                        _tags,
                        (t) => _tags = t,
                      ),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: MTSpace.md),
          child: Text(
            l.aiPrivatePickSum(privateCount(items, picked)),
            style: text.bodySmall?.copyWith(color: p.ink2),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () async {
            await ref.read(aiPrivateProvider.notifier).set(picked);
            if (context.mounted) Navigator.of(context).pop();
          },
          child: Text(l.aiSave),
        ),
      ],
    );
  }
}

/// Each name with how many clips carry it, the largest first.
List<(String, int)> _counts(Iterable<String> names) {
  final counts = <String, int>{};
  for (final n in names) {
    counts[n] = (counts[n] ?? 0) + 1;
  }
  return [for (final e in counts.entries) (e.key, e.value)]
    ..sort((a, b) => b.$2.compareTo(a.$2));
}

/// What [c] holds, each kind once, the empty ones left out.
List<String> madeLines(MTLocalizations l, AiMadeCount c) => [
  if (c.summaries > 0) l.aiMadeSummaries(c.summaries),
  if (c.transcriptions > 0) l.aiMadeTranscriptions(c.transcriptions),
  if (c.translations > 0) l.aiMadeTranslations(c.translations),
  if (c.autoTagged > 0) l.aiMadeAutoTagged(c.autoTagged),
  if (c.screenTexts > 0) l.aiMadeScreenTexts(c.screenTexts),
];

/// "Erase everything AI made?", with the numbers before the yes and what
/// stays written by name.
Future<bool> confirmErase(BuildContext context, AiMadeCount c) async {
  final l = context.mtl;
  final p = MTThemeX.of(context).palette;
  final text = Theme.of(context).textTheme;
  return await showEmberDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.aiEraseTitle),
          content: SizedBox(
            width: EmberShellSize.smallDialog,
            // A small window at the largest text scrolls rather than cuts.
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.aiEraseWhat, style: text.labelMedium),
                  const SizedBox(height: MTSpace.xs),
                  for (final line in madeLines(l, c))
                    Padding(
                      padding: const EdgeInsets.only(bottom: MTSpace.xxs),
                      child: Text('• $line', style: text.bodyMedium),
                    ),
                  const SizedBox(height: MTSpace.md),
                  Text(l.aiEraseEverywhere, style: text.bodySmall),
                  const SizedBox(height: MTSpace.xs),
                  Text(
                    l.aiEraseStays,
                    style: text.bodySmall?.copyWith(color: p.ink2),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: p.err),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l.aiEraseGo),
            ),
          ],
        ),
      ) ??
      false;
}
