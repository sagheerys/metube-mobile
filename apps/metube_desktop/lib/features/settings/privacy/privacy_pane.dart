import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/privacy_data.dart';
import '../../../data/ai/provider_data.dart';
import '../../../data/library_data.dart';
import '../../../router.dart';
import '../assistant/assistant_pane.dart' show LinkHeading;
import '../simple_panes.dart';
import 'ai_off_line.dart';
import 'privacy_dialogs.dart';
import 'sent_table.dart';

/// "Privacy": four sections for four questions. What never leaves (the
/// private folders and tags), what left (the sent log), how to erase what
/// was made, and what the app cannot protect.
class PrivacyPane extends ConsumerStatefulWidget {
  const PrivacyPane({super.key});

  /// Rows of the sent log on the page itself; the rest are one click away.
  static const sentShown = 5;

  @override
  ConsumerState<PrivacyPane> createState() => _PrivacyPaneState();
}

class _PrivacyPaneState extends ConsumerState<PrivacyPane> {
  /// The whole sent log, opened in place of the page, with a way back.
  bool _fullLog = false;

  Future<void> _erase() async {
    final count = await ref.read(aiMadeProvider.future);
    if (!mounted || !await confirmErase(context, count)) return;
    await ref.read(aiEraserProvider).eraseAll();
    if (mounted) showMTSnack(context, context.mtl.aiErased);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    if (_fullLog) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MTLinkButton(
              label: l.aiPrivacyTitle,
              icon: MTIcons.back,
              matchTextDirection: true,
              onPressed: () => setState(() => _fullLog = false),
            ),
          ),
          const SizedBox(height: MTSpace.sm),
          LinkHeading(l.aiProviderSentLog, searchId: 'priv.sent'),
          Text(l.aiSentLead, style: text.bodySmall?.copyWith(color: p.ink2)),
          const SizedBox(height: MTSpace.md),
          const SentTable(withHost: true),
          const SizedBox(height: MTSpace.sm),
          Text(l.aiSentFoot, style: text.labelSmall?.copyWith(color: p.ink3)),
        ],
      );
    }
    final made = ref.watch(aiMadeProvider).valueOrNull;
    final lines = made == null ? const <String>[] : madeLines(l, made);
    final anySent = ref.watch(aiSentProvider).valueOrNull?.isNotEmpty ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AiOffBanner(),
        Text(l.aiPrivacyHint, style: text.bodyMedium?.copyWith(color: p.ink2)),
        const SizedBox(height: MTSpace.lg),
        const _PrivateSection(),
        const SizedBox(height: MTSpace.xl),
        LinkHeading(l.aiProviderSentLog, searchId: 'priv.sent'),
        Text(l.aiSentHint, style: text.labelSmall?.copyWith(color: p.ink3)),
        const SizedBox(height: MTSpace.sm),
        const SentTable(limit: PrivacyPane.sentShown),
        // Nothing sent, nothing more to open and no failure to explain.
        if (anySent) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MTLinkButton(
              label: l.aiSentAll,
              onPressed: () => setState(() => _fullLog = true),
            ),
          ),
          Text(l.aiSentFoot, style: text.labelSmall?.copyWith(color: p.ink3)),
        ],
        const SizedBox(height: MTSpace.xl),
        LinkHeading(l.aiMadeTitle),
        SettingLine(
          title: l.aiEraseRow,
          searchId: 'priv.erase',
          value: made == null
              ? null
              : lines.isEmpty
              ? l.aiMadeNothing
              : lines.join(' · '),
          hint: l.aiEraseHint,
          // Nothing to erase, no button to press.
          trailing: lines.isEmpty
              ? null
              : MTLinkButton(
                  label: l.aiEraseButton,
                  icon: MTIcons.trash,
                  onPressed: () => unawaited(_erase()),
                ),
        ),
        const SizedBox(height: MTSpace.xl),
        LinkHeading(l.aiUnprotectedTitle, searchId: 'priv.unprotected'),
        for (final line in [
          l.aiUnprotectedProgram,
          l.aiUnprotectedHolder,
          l.aiUnprotectedProvider,
          l.aiUnprotectedNetwork,
        ])
          Padding(
            padding: const EdgeInsets.only(top: MTSpace.xs),
            child: Text(
              '• $line',
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          ),
        const SizedBox(height: MTSpace.lg),
        Text(
          l.aiPrivacyLinkLine,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: MTLinkButton(
            label: l.desktopAssistantTitle,
            icon: MTIcons.link,
            onPressed: () => context.go(EmberSettingsPane.assistant.route),
          ),
        ),
      ],
    );
  }
}

/// The private folders and tags as chips, each with a way to take it out,
/// and how many clips they set aside.
class _PrivateSection extends ConsumerWidget {
  const _PrivateSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final list = ref.watch(aiPrivateProvider).valueOrNull ?? PrivateList.empty;
    final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
    final notifier = ref.read(aiPrivateProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(l.aiPrivateTitle, searchId: 'priv.private'),
        Text(l.aiPrivateHint, style: text.bodySmall?.copyWith(color: p.ink2)),
        const SizedBox(height: MTSpace.sm),
        Wrap(
          spacing: MTSpace.xs,
          runSpacing: MTSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final f in list.folders)
              _Chip(
                icon: MTIcons.folder,
                label: f,
                onRemove: () => unawaited(
                  notifier.set(
                    PrivateList(
                      folders: {...list.folders}..remove(f),
                      tags: list.tags,
                    ),
                  ),
                ),
              ),
            for (final t in list.tags)
              _Chip(
                icon: MTIcons.tags,
                label: t,
                onRemove: () => unawaited(
                  notifier.set(
                    PrivateList(
                      folders: list.folders,
                      tags: {...list.tags}..remove(t),
                    ),
                  ),
                ),
              ),
            MTLinkButton(
              label: l.aiPrivateAdd,
              icon: MTIcons.plus,
              onPressed: () => unawaited(pickPrivate(context)),
            ),
          ],
        ),
        const SizedBox(height: MTSpace.xs),
        Text(
          list.isEmpty
              ? l.aiPrivateNone
              : '${l.aiPrivateCount(privateCount(items, list))} '
                    '${l.aiPrivateSyncs}',
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.label,
    required this.onRemove,
  });

  final MTIconData icon;
  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MTCorners.desktop.chip),
        border: Border.all(color: p.line2),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: MTSpace.sm,
          top: MTSpace.xxs,
          bottom: MTSpace.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MTIcon(icon, size: 14, color: p.ink3),
            const SizedBox(width: MTSpace.xs),
            Text(
              label,
              textDirection: mtTextDirectionOf(
                label,
                Directionality.of(context),
              ),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: p.ink),
            ),
            MTShortcutTooltip(
              message: context.mtl.aiPrivateRemove(label),
              child: IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: MTIcon(
                  MTIcons.close,
                  size: 14,
                  color: p.ink3,
                  semanticLabel: context.mtl.aiPrivateRemove(label),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
