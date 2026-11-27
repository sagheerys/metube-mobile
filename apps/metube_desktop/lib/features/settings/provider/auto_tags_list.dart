import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/auto_tags_data.dart';
import '../../../shell/context_menu.dart';
import '../assistant/assistant_pane.dart' show LinkHeading;

/// The list the model picks from, the most used first.
class AutoTagList extends ConsumerWidget {
  const AutoTagList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final view = ref.watch(autoTagViewProvider).valueOrNull;
    final counts = view?.counts() ?? const {};
    final words = (view?.words.values.toList() ?? <AutoTagWord>[])
      ..sort((a, b) => (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: MTSpace.lg),
        LinkHeading(l.autoTagsListTitle, searchId: 'tags.list'),
        Text(
          l.autoTagsListNote,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
        const SizedBox(height: MTSpace.sm),
        if (words.isEmpty)
          Text(
            l.autoTagsListEmpty,
            style: text.bodySmall?.copyWith(color: p.ink2),
          )
        else ...[
          for (final w in words) _TagRow(word: w, count: counts[w.id] ?? 0),
          const SizedBox(height: MTSpace.sm),
          Text(
            l.autoTagsListFoot,
            style: text.bodySmall?.copyWith(color: p.ink2),
          ),
        ],
      ],
    );
  }
}

enum _TagChoice { rename, removeAll }

class _TagRow extends ConsumerWidget {
  const _TagRow({required this.word, required this.count});

  final AutoTagWord word;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final name = autoTagLabel(l, word);
    return Container(
      constraints: const BoxConstraints(minHeight: MTSpace.xxl),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: p.line,
            width: MTThemeX.of(context).hairline,
          ),
        ),
      ),
      child: Row(
        children: [
          MTIcon(MTIcons.tags, size: 16, color: p.ink3),
          const SizedBox(width: MTSpace.sm),
          Expanded(child: Text(name, style: text.bodyMedium)),
          Text(
            mtLtrRun('$count'),
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
          Builder(
            builder: (anchor) => IconButton(
              tooltip: l.desktopMore,
              icon: MTIcon(MTIcons.more, size: 16, color: p.ink2),
              onPressed: () => unawaited(_menu(anchor, ref, name)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _menu(BuildContext anchor, WidgetRef ref, String name) async {
    final l = anchor.mtl;
    final box = anchor.findRenderObject()! as RenderBox;
    final picked = await showEmberMenu<_TagChoice>(
      anchor,
      box.localToGlobal(box.size.bottomLeft(Offset.zero)),
      [
        EmberMenuEntry(_TagChoice.rename, MTIcons.edit, l.autoTagsRename),
        EmberMenuEntry(
          _TagChoice.removeAll,
          MTIcons.trash,
          l.autoTagsRemoveAll,
          danger: true,
        ),
      ],
    );
    if (!anchor.mounted || picked == null) return;
    final store = ref.read(autoTagStoreProvider);
    switch (picked) {
      case _TagChoice.rename:
        final to = await promptMTText(
          anchor,
          title: l.autoTagsRenameTitle,
          confirmLabel: l.rename,
          initialValue: name,
          maxLength: autoTagMaxLength,
        );
        final clean = to == null ? null : autoTagName(to);
        if (clean == null || clean == name) return;
        await store.rename(word.id, clean);
      case _TagChoice.removeAll:
        final sure = await showMTConfirm(
          anchor,
          title: l.autoTagsRemoveAllTitle(name),
          message: l.autoTagsRemoveAllBody,
          confirmLabel: l.autoTagsRemoveAll,
          cancelLabel: l.cancel,
          destructive: true,
        );
        if (!sure) return;
        await store.removeEverywhere(word.id);
    }
    autoTagsChangedBy(ref);
  }
}
