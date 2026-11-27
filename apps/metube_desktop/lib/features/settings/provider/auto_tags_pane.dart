import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/auto_tag_runner.dart';
import '../../../data/ai/auto_tags_data.dart';
import '../../../data/ai/provider_data.dart';
import '../../../data/library_data.dart';
import '../simple_panes.dart';
import 'auto_tags_dialogs.dart';
import 'auto_tags_list.dart';
import 'provider_pickers.dart';

/// "Automatic tags", opened from its line on the provider page: the
/// switch, the model, where the tagging stands, and the list the model
/// picks from, each tag with its count, a rename and "remove from every
/// clip".
class AutoTagsPane extends ConsumerWidget {
  const AutoTagsPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final on = ref.watch(autoTagsOnProvider).valueOrNull ?? false;
    final work = ref.watch(autoTagWorkProvider);
    final model = ref.watch(autoTagModelProvider);
    final local =
        ref.watch(aiProviderStateProvider).valueOrNull?.settings?.local ??
        false;
    final failure = work.failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (work.running) _Progress(work: work),
        SwitchLine(
          title: l.aiTaskTags,
          searchId: 'tags.on',
          hint: on ? l.autoTagsSwitchHint : l.autoTagsOffHint,
          value: on,
          onChanged: model == null && !on
              ? null
              : (v) => unawaited(
                  v ? turnOn(context, ref) : _turnOff(context, ref),
                ),
        ),
        if (model == null)
          SettingLine(
            title: l.autoTagsModel,
            hint: l.autoTagsNoModel,
            searchId: 'tags.model',
          ),
        if (on) ...[
          SettingLine(
            title: l.autoTagsModel,
            searchId: 'tags.model',
            value: model ?? l.aiProviderNoModel,
            trailing: MTLinkButton(
              label: l.aiProviderEdit,
              onPressed: () => unawaited(_pickModel(context, ref, model)),
            ),
          ),
          if (failure != null)
            SettingLine(
              title: l.autoTagsStatus,
              searchId: SettingLine.unlisted,
              value: failureText(l, failure, local: local),
              trailing: MTLinkButton(
                label: l.autoTagsResume,
                icon: MTIcons.refresh,
                onPressed: () => unawaited(
                  ref.read(autoTagWorkProvider.notifier).tagLibrary(),
                ),
              ),
            )
          else if (!work.running)
            const _Status(),
          if (work.waiting > 0)
            SettingLine(
              title: l.autoTagsStatus,
              searchId: SettingLine.unlisted,
              value: l.autoTagsWaiting(work.waiting),
              trailing: MTLinkButton(
                label: l.autoTagsApprove,
                onPressed: () => unawaited(
                  ref.read(autoTagWorkProvider.notifier).approveWaiting(),
                ),
              ),
            ),
          const AutoTagList(),
        ],
      ],
    );
  }

  Future<void> _pickModel(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final m = await pickModel(context, current: current);
    if (m == null || m.isEmpty) return;
    await ref
        .read(aiProviderStateProvider.notifier)
        .change((s) => s.copyWith(models: {...s.models, AiTask.tags: m}));
  }

  Future<void> _turnOff(BuildContext context, WidgetRef ref) async {
    final delete = await askTurnOff(context);
    if (delete == null) return;
    ref.read(autoTagWorkProvider.notifier).pause();
    if (delete) await ref.read(autoTagStoreProvider).deleteAll();
    await ref.read(autoTagsOnProvider.notifier).set(false);
    autoTagsChangedBy(ref);
  }
}

/// Turning the tags on: the dialog first, then "try on five" or the whole
/// library. Nothing is sent before the user's answer.
Future<void> turnOn(BuildContext context, WidgetRef ref) async {
  var choice = await askTurnOn(context);
  while (choice == AutoTagsStart.tryFive) {
    if (!context.mounted) return;
    final after = await showTryFive(context);
    if (after == AutoTagsAfterFive.rest) {
      choice = AutoTagsStart.library;
    } else if (after == AutoTagsAfterFive.otherModel && context.mounted) {
      final m = await pickModel(
        context,
        current: ref.read(autoTagModelProvider),
      );
      if (m != null && m.isNotEmpty) {
        await ref
            .read(aiProviderStateProvider.notifier)
            .change((s) => s.copyWith(models: {...s.models, AiTask.tags: m}));
      }
      if (!context.mounted) return;
      choice = await askTurnOn(context);
    } else {
      return;
    }
  }
  if (choice != AutoTagsStart.library) return;
  await ref.read(autoTagsOnProvider.notifier).set(true);
  unawaited(ref.read(autoTagWorkProvider.notifier).tagLibrary());
}

/// The library being tagged: how far, a bar, and a pause.
class _Progress extends ConsumerWidget {
  const _Progress({required this.work});

  final AutoTagWork work;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final share = work.total == 0 ? 0.0 : work.done / work.total;
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.autoTagsBusy('${work.done}', '${work.total}'),
                  style: text.bodyMedium,
                ),
                MTProgressBar(value: share),
                Text(
                  l.autoTagsBusyHint,
                  style: text.bodySmall?.copyWith(color: p.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: MTSpace.md),
          MTLinkButton(
            label: l.autoTagsPause,
            onPressed: ref.read(autoTagWorkProvider.notifier).pause,
          ),
        ],
      ),
    );
  }
}

/// How many clips are tagged and how many were left without a tag; or,
/// before the library was tagged or after a pause, the way to go on.
class _Status extends ConsumerWidget {
  const _Status();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final work = ref.watch(autoTagWorkProvider);
    final view = ref.watch(autoTagViewProvider).valueOrNull;
    final seen = ref.watch(autoTagSeenProvider).valueOrNull ?? const {};
    final urls = {
      for (final i in ref.watch(libraryItemsProvider).valueOrNull ?? const [])
        i.canonicalUrl,
    };
    final tagged = view?.byClip.keys.where(urls.contains).length ?? 0;
    final read = seen.keys.where(urls.contains).length;
    final untagged = read > tagged ? read - tagged : 0;
    final unread = urls.length - read;
    return SettingLine(
      title: l.autoTagsStatus,
      searchId: SettingLine.unlisted,
      value: work.paused
          ? l.autoTagsPaused
          : read == 0
          ? l.autoTagsNotYet
          : mtMetaLine([
              l.autoTagsTagged(tagged),
              if (untagged > 0) l.autoTagsUntagged(untagged),
            ]),
      hint: untagged > 0 && !work.paused ? l.autoTagsStatusHint : null,
      trailing: work.paused || unread > 0
          ? MTLinkButton(
              label: work.paused ? l.autoTagsResume : l.autoTagsTagLibrary,
              onPressed: () => unawaited(
                ref.read(autoTagWorkProvider.notifier).tagLibrary(),
              ),
            )
          : null,
    );
  }
}
