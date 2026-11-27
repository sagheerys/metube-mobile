import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import 'privacy_data.dart';
import 'privacy_sheets.dart';
import 'provider_data.dart';
import 'provider_parts.dart';

/// **"Stop all AI"**, at the head of the AI settings: on means AI works.
/// Read by a screen reader as the switch of the whole group, by the
/// group's name, so on and off mean what they say.
class AiGroupSwitch extends ConsumerWidget {
  const AiGroupSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final off = ref.watch(aiOffProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (off)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: MTSpace.xs),
            child: Text(
              l.aiAllStopped,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: p.err, fontWeight: FontWeight.w700),
            ),
          ),
        MTSwitch(
          value: !off,
          semanticLabel: l.settingsGroupAi,
          onChanged: (on) =>
              unawaited(ref.read(aiOffProvider.notifier).set(!on)),
        ),
      ],
    );
  }
}

/// The line at the top of an AI page while everything is stopped.
class AiOffBanner extends ConsumerWidget {
  const AiOffBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(aiOffProvider)) return const SizedBox.shrink();
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.err.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(MTRadius.card),
          border: Border.all(color: p.err.withValues(alpha: 0.4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(MTSpace.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.mtl.aiAllStoppedBodyPhone,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(width: MTSpace.sm),
              const AiGroupSwitch(),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Privacy": what never leaves (the private folders and tags), what left
/// this phone, how to erase what was made, and what the app cannot
/// protect. One page that scrolls.
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  /// Rows of the sent log on the page; the rest are one tap away.
  static const sentShown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final made = ref.watch(aiMadeProvider).valueOrNull;
    final lines = made == null ? const <String>[] : madeLines(l, made);
    return MTSettingsPage(
      title: l.aiPrivacyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.aiPrivacyHintPhone,
            style: text.bodyMedium?.copyWith(color: p.ink2),
          ),
          const AiOffBanner(),
          const _PrivateCard(),
          ProviderCard(
            title: l.aiProviderSentLog,
            children: [
              MTSettingFlash(
                id: MTSettingFlash.unlisted,
                child: ProviderRow(title: l.aiSentHintPhone),
              ),
              ...sentRows(context, ref, limit: sentShown),
              // Nothing sent, nothing more to open and no failure to explain.
              if (ref.watch(aiSentProvider).valueOrNull?.isNotEmpty ?? false)
                MTSettingFlash(
                  id: 'priv.sent',
                  child: ProviderRow(
                    title: l.aiSentAll,
                    hint: l.aiSentFoot,
                    onTap: () => unawaited(openFullLog(context)),
                  ),
                ),
            ],
          ),
          ProviderCard(
            title: l.aiMadeTitle,
            children: [
              MTSettingFlash(
                id: 'priv.erase',
                child: ProviderRow(
                  title: l.aiEraseRow,
                  value: made == null
                      ? null
                      : lines.isEmpty
                      ? l.aiMadeNothing
                      : lines.join(' · '),
                  hint: l.aiEraseHint,
                  // Nothing to erase, nothing to press. It asks before it
                  // erases.
                  trailing: lines.isEmpty
                      ? null
                      : MTIcon(MTIcons.trash, size: 20, color: p.err),
                  onTap: lines.isEmpty
                      ? null
                      : () => unawaited(eraseWithConfirm(context, ref)),
                ),
              ),
            ],
          ),
          ProviderCard(
            title: l.aiUnprotectedTitle,
            children: [
              for (final line in [
                l.aiUnprotectedHolder,
                l.aiUnprotectedProviderPhone,
                l.aiUnprotectedNetwork,
              ])
                MTSettingFlash(
                  id: MTSettingFlash.unlisted,
                  child: ProviderRow(title: line),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The private folders and tags as chips, each with a way to take it out,
/// and how many clips they set aside.
class _PrivateCard extends ConsumerWidget {
  const _PrivateCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final list = ref.watch(aiPrivateProvider).valueOrNull ?? PrivateList.empty;
    final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
    final notifier = ref.read(aiPrivateProvider.notifier);
    return ProviderCard(
      title: l.aiPrivateTitle,
      children: [
        MTSettingFlash(
          id: 'priv.private',
          child: ProviderRow(
            title: l.aiPrivateHintPhone,
            hint: list.isEmpty
                ? l.aiPrivateNone
                : '${l.aiPrivateCount(privateCount(items, list))} '
                      '${l.aiPrivateSyncs}',
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            MTSpace.md,
            0,
            MTSpace.md,
            MTSpace.sm,
          ),
          child: Wrap(
            spacing: MTSpace.xs,
            runSpacing: MTSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final f in list.folders)
                InputChip(
                  avatar: const MTIcon(MTIcons.folder, size: 16),
                  label: Text(f),
                  deleteButtonTooltipMessage: l.aiPrivateRemove(f),
                  onDeleted: () => unawaited(
                    notifier.set(
                      PrivateList(
                        folders: {...list.folders}..remove(f),
                        tags: list.tags,
                      ),
                    ),
                  ),
                ),
              for (final t in list.tags)
                InputChip(
                  avatar: const MTIcon(MTIcons.tags, size: 16),
                  label: Text(t),
                  deleteButtonTooltipMessage: l.aiPrivateRemove(t),
                  onDeleted: () => unawaited(
                    notifier.set(
                      PrivateList(
                        folders: list.folders,
                        tags: {...list.tags}..remove(t),
                      ),
                    ),
                  ),
                ),
              ActionChip(
                avatar: const MTIcon(MTIcons.plus, size: 16),
                label: Text(l.aiPrivateAdd),
                onPressed: () => unawaited(pickPrivate(context)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
