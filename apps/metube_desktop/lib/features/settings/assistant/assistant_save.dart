import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show shownAssistant;
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_settings.dart';
import '../../../data/link/save_pending.dart';
import '../../../data/link/save_requests_data.dart';
import '../simple_panes.dart';
import '../../stats/stats_page.dart' show westernDigits;
import 'assistant_pane.dart' show LinkHeading, LinkRowLayout;
import 'assistant_accept.dart';
import 'assistant_save_dialog.dart';
import 'assistant_summary_dialog.dart';
import 'assistant_translation_dialog.dart';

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
          searchId: 'link.save',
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
    // A summary that would replace one is looked at on its own.
    final safe = pending.where((s) => !s.replaces && !s.busy).length;
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinkHeading(
            l.desktopAssistantPending,
            trailing: safe == 0
                ? null
                : MTLinkButton(
                    label: l.desktopAssistantAcceptAll(safe),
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
    final pending = [
      for (final s in ref.read(pendingSavesProvider))
        if (!s.replaces && !s.busy) s,
    ];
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
  if (s.isTranslation) {
    return l.desktopAssistantPendingTranslation(
      mtName(s.items.single.title),
      mtSpokenLanguageName(s.request.name),
    );
  }
  if (s.isSummary) {
    return l.desktopAssistantPendingSummary(mtName(s.items.single.title));
  }
  final name = mtName(s.request.name);
  return s.isTag
      ? l.desktopAssistantPendingTag(name)
      : s.playlist == null
      ? l.desktopAssistantPendingList(name)
      : l.desktopAssistantPendingAddTo(name);
}

String pendingLine(MTLocalizations l, PendingSave s) {
  if (s.translation case final t?) {
    return mtMetaLine([
      l.desktopAssistantPendingTranslationLines(
        westernDigits('${t.lines}'),
        mtSpokenLanguageName(t.transcript.from ?? ''),
      ),
      if (t.existing != null) l.desktopAssistantPendingTranslationReplaces,
    ]);
  }
  if (s.isSummary) {
    return s.busy
        ? l.desktopAssistantPendingSummaryBusy
        : s.replaces
        ? l.desktopAssistantPendingSummaryReplaces
        : l.desktopAssistantPendingSummaryNew;
  }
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

  /// The request's own dialog: what it would keep, before anything is.
  Future<void> _open(BuildContext context) => save.isTranslation
      ? showTranslationRequestDialog(context, save)
      : save.isSummary
      ? showSummaryRequestDialog(context, save)
      : showSaveRequestDialog(context, save);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(MTCorners.desktop.card),
      onTap: () => unawaited(_open(context)),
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
                // A replacement is accepted from its dialog, where the
                // summary and the one it replaces are named.
                onPressed: save.busy
                    ? null
                    : () => unawaited(
                        save.replaces
                            ? _open(context)
                            : acceptSave(context, ref, save),
                      ),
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
                  save.isTranslation
                      ? MTIcons.translate
                      : save.isSummary
                      ? MTIcons.summary
                      : save.isTag
                      ? MTIcons.tags
                      : MTIcons.queue,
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
