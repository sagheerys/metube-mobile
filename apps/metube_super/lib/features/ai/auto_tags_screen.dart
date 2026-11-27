import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import 'auto_tags_data.dart';
import 'provider_data.dart';
import 'provider_dialogs.dart';
import 'provider_parts.dart';
import 'provider_sheets.dart';

/// "Automatic tags" on the phone, opened from its line on the provider
/// page: whether this phone tags a clip when asked, the model, how much of
/// the library is tagged, and the one list every device tags from. The
/// library itself is tagged on the computer.
class AutoTagsScreen extends ConsumerWidget {
  const AutoTagsScreen({super.key, this.onBack});

  /// Back to the provider page beside the settings list on a tablet; on a
  /// phone the page was pushed, and the bar's own arrow goes back.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final here = ref.watch(autoTagsHereProvider).valueOrNull ?? false;
    final model = ref.watch(autoTagModelProvider);
    final view = ref.watch(autoTagViewProvider).valueOrNull;
    final urls = {
      for (final i in ref.watch(libraryItemsProvider).valueOrNull ?? const [])
        i.canonicalUrl,
    };
    final tagged = view?.byClip.keys.where(urls.contains).length ?? 0;
    final counts = view?.counts() ?? const <String, int>{};
    final words = (view?.words.values.toList() ?? <AutoTagWord>[])
      ..sort((a, b) => (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0));
    return Scaffold(
      appBar: AppBar(
        leading: onBack == null ? null : BackButton(onPressed: onBack),
        title: Text(l.aiTaskTags),
      ),
      body: MTReadableWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            MTSpace.pagePad,
            0,
            MTSpace.pagePad,
            MTSpace.xl + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            ProviderCard(
              children: [
                MTSettingFlash(
                  id: 'tags.here',
                  child: ProviderRow(
                    title: l.autoTagsHere,
                    hint: model == null
                        ? l.autoTagsModelFirst
                        : l.autoTagsHereHint,
                    trailing: Switch(
                      value: here,
                      onChanged: model == null && !here
                          ? null
                          : (on) => unawaited(
                              ref.read(autoTagsHereProvider.notifier).set(on),
                            ),
                    ),
                    onTap: model == null && !here
                        ? null
                        : () => unawaited(
                            ref.read(autoTagsHereProvider.notifier).set(!here),
                          ),
                  ),
                ),
                // The model is chosen here, the provider page's line only
                // opening this one.
                MTSettingFlash(
                  id: 'tags.model',
                  child: ProviderRow(
                    title: l.autoTagsModel,
                    value: modelValue(l, model),
                    onTap: () => unawaited(_pickModel(context, ref)),
                  ),
                ),
                MTSettingFlash(
                  id: MTSettingFlash.unlisted,
                  child: ProviderRow(
                    title: l.autoTagsInLibrary,
                    value: tagged == 0
                        ? l.autoTagsNotYet
                        : l.autoTagsTagged(tagged),
                  ),
                ),
              ],
            ),
            const SizedBox(height: MTSpace.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MTIcon(MTIcons.swap, size: 18, color: p.ink2),
                const SizedBox(width: MTSpace.sm),
                Expanded(
                  child: Text(
                    l.autoTagsEmberNote,
                    style: text.bodySmall?.copyWith(color: p.ink2),
                  ),
                ),
              ],
            ),
            ProviderCard(
              title: l.autoTagsListTitle,
              children: [
                if (words.isEmpty)
                  MTSettingFlash(
                    id: MTSettingFlash.unlisted,
                    child: ProviderRow(title: l.autoTagsListEmpty),
                  )
                else
                  for (final w in words)
                    _TagRow(word: w, count: counts[w.id] ?? 0),
              ],
            ),
            const SizedBox(height: MTSpace.sm),
            Text(
              '${l.autoTagsListShared}. ${l.autoTagsListNote}',
              style: text.bodySmall?.copyWith(color: p.ink3),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickModel(BuildContext context, WidgetRef ref) async {
    final m = await pickModel(
      context,
      ref,
      current: ref.read(autoTagModelProvider),
    );
    if (m == null || m.isEmpty) return;
    await ref
        .read(aiProviderStateProvider.notifier)
        .change((s) => s.copyWith(models: {...s.models, AiTask.tags: m}));
  }
}

class _TagRow extends ConsumerWidget {
  const _TagRow({required this.word, required this.count});

  final AutoTagWord word;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final name = autoTagLabel(context.mtl, word);
    return InkWell(
      onTap: () => unawaited(_actions(context, ref, name)),
      child: Container(
        // The card's other rows keep this margin from its edge.
        padding: const EdgeInsets.symmetric(horizontal: MTSpace.md),
        constraints: const BoxConstraints(minHeight: MTSpace.xxl),
        child: Row(
          children: [
            MTIcon(MTIcons.tags, size: 16, color: p.ink3),
            const SizedBox(width: MTSpace.sm),
            Expanded(child: Text(name, style: text.bodyMedium)),
            Text(
              mtLtrRun('$count'),
              style: text.labelSmall?.copyWith(color: p.ink3),
            ),
            const SizedBox(width: MTSpace.xs),
            MTIcon(
              MTIcons.forward,
              matchTextDirection: true,
              size: 16,
              color: p.ink3,
            ),
          ],
        ),
      ),
    );
  }

  /// A tag's two actions, in a sheet: rename it, or take it off every clip.
  Future<void> _actions(
    BuildContext context,
    WidgetRef ref,
    String name,
  ) async {
    final l = context.mtl;
    final store = ref.read(autoTagStoreProvider);
    final picked = await showMTSheet<int>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            MTSpace.pagePad,
            MTSpace.pagePad,
            MTSpace.pagePad,
            mtSheetBottomPad(sheet),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MTSectionHeader(title: name, trailing: l.autoTagsClips(count)),
              ListTile(
                leading: const MTIcon(MTIcons.edit),
                title: Text(l.autoTagsRename),
                onTap: () => Navigator.pop(sheet, 0),
              ),
              ListTile(
                leading: MTIcon(
                  MTIcons.trash,
                  color: MTThemeX.of(sheet).palette.err,
                ),
                title: Text(
                  l.autoTagsRemoveAll,
                  style: TextStyle(color: MTThemeX.of(sheet).palette.err),
                ),
                onTap: () => Navigator.pop(sheet, 1),
              ),
              Text(
                l.autoTagsSheetNote,
                style: Theme.of(sheet).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || picked == null) return;
    if (picked == 0) {
      final to = await askText(
        context,
        title: l.autoTagsRenameTitle,
        initial: name,
      );
      final clean = to == null ? null : autoTagName(to);
      if (clean == null || clean == name) return;
      await store.rename(word.id, clean);
    } else {
      final sure = await showMTConfirm(
        context,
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
