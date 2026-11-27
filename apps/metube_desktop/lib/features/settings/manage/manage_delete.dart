import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/folders_data.dart';
import '../../../data/sync_data.dart';
import '../../../data/transcripts_data.dart';
import 'manage_data.dart';

/// Asks before [texts] go, saying how many, what goes with them, what
/// stays, and where it applies; then deletes and says what went.
/// [platformStays] is the platform's transcripts a "machine-made only"
/// deletion leaves, said as such.
Future<void> confirmAndDelete(
  BuildContext context,
  WidgetRef ref,
  TranscriptCensus census,
  List<TranscriptEntry> texts, {
  int? platformStays,
}) async {
  if (texts.isEmpty) return;
  final plan = await planDeletion(ref, census, texts);
  if (!context.mounted) return;
  final l = context.mtl;
  final count = l.transcriptsManageCount(texts.length);
  final clips = {for (final e in texts) e.canonicalUrl}.length;
  // Some platform transcripts cannot be fetched again: the clip left the
  // site. So the dialog offers a copy first, and says what search loses.
  final platform = texts.any((e) => !e.machineMade);
  // Said only to someone who syncs: to anyone else "your other devices"
  // would be a worry about nothing.
  final synced = ref.read(syncSettingsProvider).valueOrNull?.on ?? false;
  final sure = await showMTConfirm(
    context,
    title: l.transcriptsManageDeleteTitle(count),
    message: '$count ${l.transcriptsManageForClips(clips)}.',
    confirmLabel: l.transcriptsManageDeleteGo(count),
    cancelLabel: l.cancel,
    destructive: true,
    preview: MTDialogFacts(
      facts: [
        if (plan.cards > 0)
          (l.transcriptsManageWith, l.transcriptsManageCards(plan.cards)),
        if (plan.derived > 0)
          (l.transcriptsManageStays, l.transcriptsManageDerived(plan.derived)),
        if (platformStays case final n? when n > 0)
          (l.transcriptsManageStays, l.transcriptsManagePlatformStays(n)),
        if (platform)
          (l.transcriptsManageAfter, l.transcriptsManagePlatformAfter),
        if (synced)
          (l.transcriptsManageWhere, l.desktopTranscriptsManageWhereValue),
      ],
      action: platform
          ? MTLinkButton(
              label: l.transcriptsManageExportFirst,
              icon: MTIcons.saveTo,
              onPressed: () => unawaited(exportTexts(context, ref, texts)),
            )
          : null,
    ),
  );
  if (!sure || !context.mounted) return;
  final (gone, cards) = await deleteTexts(ref, texts);
  if (!context.mounted) return;
  final went = l.transcriptsManageCount(gone);
  showMTNotice(
    context,
    message: cards > 0
        ? l.transcriptsManageDeletedWith(
            went,
            l.transcriptsManageCardsShort(cards),
          )
        : l.transcriptsManageDeleted(went),
  );
}

/// [texts] in the file the phone imports, saved where the user chooses.
Future<void> exportTexts(
  BuildContext context,
  WidgetRef ref,
  List<TranscriptEntry> texts,
) async {
  final store = ref.read(transcriptStoreProvider);
  if (store == null) return;
  final whole = [
    for (final e in texts)
      ?await store.read(e.canonicalUrl, e.language, source: e.source),
  ];
  final folders = ref.read(desktopFoldersProvider);
  const name = 'transcripts.json';
  final saved = await folders.saveText(
    name: name,
    text: TranscriptBundle.encode(whole),
  );
  if (saved == null || !context.mounted) return;
  final l = context.mtl;
  showMTNotice(
    context,
    message: l.desktopExported(name),
    actionLabel: l.desktopShowInFolder,
    onAction: () => unawaited(folders.reveal(saved)),
  );
}
