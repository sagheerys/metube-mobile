import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../sync/phone_sync_settings.dart';
import '../transcripts_section.dart';
import '../transcripts_state.dart';
import 'manage_data.dart';

/// The name a source is shown by.
String sourceName(MTLocalizations l, String group) => switch (group) {
  Transcript.speech => l.transcriptsManageSpeech,
  Transcript.translation => l.transcriptsManageTranslation,
  Transcript.assistant => l.transcriptsManageAssistant,
  _ => l.transcriptsManagePlatform,
};

/// The name a model is shown by: a hearing model by its short name, a
/// language model by its own id.
String modelName(MTLocalizations l, String group, String? model) {
  if (model == null || model.isEmpty) return l.transcriptsManageNoModel;
  return group == Transcript.speech ? hearingModelName(model) : model;
}

/// A row's or a pick's whole name: its source, and its model when one.
String pickName(MTLocalizations l, TranscriptPick pick) => pick.anyModel
    ? sourceName(l, pick.group)
    : mtMetaLine([
        sourceName(l, pick.group),
        mtLtrRun(modelName(l, pick.group, pick.model)),
      ]);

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
  final synced = ref.read(phoneSyncSettingsProvider).valueOrNull?.on ?? false;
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
        if (synced) (l.transcriptsManageWhere, l.transcriptsManageWhereValue),
      ],
      action: platform
          ? TextButton.icon(
              onPressed: () => unawaited(_share(context, ref, texts)),
              icon: const MTIcon(MTIcons.share, size: 18),
              label: Text(l.transcriptsManageExportFirst),
            )
          : null,
    ),
  );
  if (!sure || !context.mounted) return;
  final (gone, cards) = await deleteTexts(ref, texts);
  if (!context.mounted) return;
  final went = l.transcriptsManageCount(gone);
  showMTSnack(
    context,
    cards > 0
        ? l.transcriptsManageDeletedWith(
            went,
            l.transcriptsManageCardsShort(cards),
          )
        : l.transcriptsManageDeleted(went),
    type: MTSnackType.success,
  );
}

/// [texts] in the file another device imports, through the share sheet.
Future<void> _share(
  BuildContext context,
  WidgetRef ref,
  List<TranscriptEntry> texts,
) => shareTranscripts(context, ref, () async {
  final store = await ref.read(transcriptStoreProvider.future);
  return TranscriptBundle.encode([
    for (final e in texts)
      ?await store.read(e.canonicalUrl, e.language, source: e.source),
  ]);
});
