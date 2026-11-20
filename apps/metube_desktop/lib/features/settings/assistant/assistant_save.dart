import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart' show MTConstants;
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_settings.dart';
import '../../../data/link/save_pending.dart';
import '../../../data/link/save_requests_data.dart';
import '../../../router.dart';
import '../simple_panes.dart';
import 'assistant_pane.dart' show LinkHeading, LinkRowLayout;
import 'assistant_save_dialog.dart';

/// "Allow saving": the third switch of the page, after reading and
/// preparing. On, a linked assistant may ask to add a tag or make a
/// playlist; nothing is saved until the user accepts the request below.
class SaveSwitch extends ConsumerWidget {
  const SaveSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final on = ref.watch(linkSettingsProvider.select((s) => s.save));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchLine(
          title: l.desktopAssistantSave,
          hint: on ? l.desktopAssistantSaveOn : l.desktopAssistantSaveOff,
          value: on,
          onChanged: (value) =>
              unawaited(ref.read(linkSettingsProvider.notifier).setSave(value)),
        ),
        if (on)
          Padding(
            padding: const EdgeInsets.only(top: MTSpace.xs),
            child: Text(
              l.desktopAssistantSaveNever,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: p.ink3),
            ),
          ),
      ],
    );
  }
}

/// "Requests waiting for your approval": shown only while one waits.
class PendingSavesSection extends ConsumerWidget {
  const PendingSavesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final pending = ref.watch(pendingSavesProvider);
    if (pending.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinkHeading(
            l.desktopAssistantPending,
            // A tag or a playlist replaces nothing, so all of them qualify.
            trailing: MTLinkButton(
              label: l.desktopAssistantAcceptAll(pending.length),
              icon: MTIcons.check,
              onPressed: () => unawaited(_acceptAll(context, ref)),
            ),
          ),
          const SizedBox(height: MTSpace.xs),
          for (final save in pending) _PendingRow(save: save),
          const SizedBox(height: MTSpace.xs),
          Text(
            l.desktopAssistantPendingNote,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
  }

  static Future<void> _acceptAll(BuildContext context, WidgetRef ref) async {
    final pending = [...ref.read(pendingSavesProvider)];
    for (final save in pending) {
      if (!context.mounted) return;
      await acceptSave(context, ref, save);
    }
  }
}

/// The request's kind and what accepting it adds, for its row.
/// The name is isolated: an Arabic name inside English quotes, or the
/// other way round, would carry the quote marks to the wrong ends.
String pendingTitle(MTLocalizations l, PendingSave s) {
  final name = mtName(s.request.name);
  return s.isTag
      ? l.desktopAssistantPendingTag(name)
      : s.playlist == null
      ? l.desktopAssistantPendingList(name)
      : l.desktopAssistantPendingAddTo(name);
}

String pendingLine(MTLocalizations l, PendingSave s) {
  final adds = s.adds.length;
  if (s.isTag) {
    return s.tagExists
        ? l.desktopAssistantPendingOldTag(adds)
        : l.desktopAssistantPendingNewTag(adds);
  }
  if (s.playlist == null) return l.desktopAssistantPendingNewList(adds);
  final already = s.items.length - adds;
  return mtMetaLine([
    l.desktopAssistantPendingOldList(adds),
    if (adds > 0 && already > 0) l.desktopAssistantPendingAlready(already),
  ]);
}

/// The names some MCP clients give themselves, as their users know them.
const _clientNames = {
  'claude-ai': 'Claude Desktop',
  'claude-code': 'Claude Code',
};

/// [raw], the name the assistant sent, as the user knows that assistant.
String shownAssistant(String raw) => _clientNames[raw.toLowerCase()] ?? raw;

/// Who asked and when, after the request's own line.
String pendingWho(BuildContext context, PendingSave s) => mtMetaLine([
  switch (s.request.assistant) {
    final who? => shownAssistant(who),
    null => context.mtl.desktopAssistantSomeAssistant,
  },
  mtTimeAgo(context, s.request.askedAt.toLocal()),
]);

class _PendingRow extends ConsumerWidget {
  const _PendingRow({required this.save});

  final PendingSave save;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(MTCorners.desktop.card),
      onTap: () => unawaited(showSaveRequestDialog(context, save)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
        child: LinkRowLayout(
          action: Wrap(
            spacing: MTSpace.md,
            alignment: WrapAlignment.end,
            children: [
              MTLinkButton(
                label: l.desktopAssistantAccept,
                icon: MTIcons.check,
                onPressed: () => unawaited(acceptSave(context, ref, save)),
              ),
              MTLinkButton(
                label: l.desktopAssistantDecline,
                onPressed: () => unawaited(
                  ref.read(pendingSavesProvider.notifier).decline(save.id),
                ),
              ),
            ],
          ),
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: p.cardAlt,
                borderRadius: BorderRadius.circular(MTCorners.desktop.chip),
              ),
              child: Padding(
                padding: const EdgeInsets.all(MTSpace.xs),
                child: MTIcon(
                  save.isTag ? MTIcons.tags : MTIcons.queue,
                  size: 18,
                  color: p.ink2,
                ),
              ),
            ),
            const SizedBox(width: MTSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pendingTitle(l, save),
                    style: text.bodyMedium?.copyWith(color: p.ink),
                  ),
                  Text(
                    mtMetaLine([
                      pendingLine(l, save),
                      pendingWho(context, save),
                    ]),
                    style: text.labelSmall?.copyWith(color: p.ink3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Saves [save] (only the clips in [only] when given) and says what was
/// done, with "Open it" for a playlist.
Future<void> acceptSave(
  BuildContext context,
  WidgetRef ref,
  PendingSave save, {
  Set<String>? only,
}) async {
  final l = context.mtl;
  final router = GoRouter.of(context);
  final outcome = await ref
      .read(pendingSavesProvider.notifier)
      .accept(save.id, only: only);
  if (!context.mounted) return;
  final name = mtName(save.request.name);
  switch (outcome) {
    case SaveTagLimit():
      showMTNotice(
        context,
        message: l.tagLimitReached(MTConstants.maxTags),
        kind: MTNoticeKind.failed,
      );
    case SaveGone():
      showMTNotice(context, message: l.desktopAssistantSaveGone);
    case SaveDone(:final added, :final playlistId):
      showMTNotice(
        context,
        kind: MTNoticeKind.done,
        message: save.isTag
            ? l.desktopAssistantSavedTag(name, added)
            : save.playlist == null
            ? l.desktopAssistantSavedList(name, added)
            : l.desktopAssistantSavedAdded(name, added),
        actionLabel: playlistId == null ? null : l.desktopAssistantOpenList,
        onAction: playlistId == null
            ? null
            : () => router.go(EmberRoutes.playlist(playlistId)),
      );
  }
}
