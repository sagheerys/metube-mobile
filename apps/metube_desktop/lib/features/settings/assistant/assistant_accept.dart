import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart' show MTConstants;
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/card_data.dart';
import '../../../data/link/save_pending.dart';
import '../../../data/link/save_requests_data.dart';
import '../../../router.dart';

/// Saves [save] (only the clips in [only] when given; over the clip's own
/// summary only with [replace]) and says what was done, with "Open it" for
/// a playlist and "Undo" for a summary that replaced one.
Future<void> acceptSave(
  BuildContext context,
  WidgetRef ref,
  PendingSave save, {
  Set<String>? only,
  bool replace = false,
}) async {
  final l = context.mtl;
  final router = GoRouter.of(context);
  final outcome = await ref
      .read(pendingSavesProvider.notifier)
      .accept(save.id, only: only, replace: replace);
  if (!context.mounted) return;
  final name = mtName(save.request.name);
  if (save.isTranslation && outcome is SaveDone) {
    showMTNotice(
      context,
      kind: MTNoticeKind.done,
      message: l.desktopAssistantSavedTranslation(
        mtName(save.items.single.title),
      ),
    );
    return;
  }
  if (save.isSummary && outcome is SaveDone) {
    final title = mtName(save.items.single.title);
    final replaced = outcome.replaced;
    showMTNotice(
      context,
      kind: MTNoticeKind.done,
      message: replaced == null
          ? l.desktopAssistantSavedSummary(title)
          : l.desktopAssistantReplacedSummary(title),
      actionLabel: replaced == null ? null : l.undo,
      onAction: replaced == null
          ? null
          : () => unawaited(undoCard(ref, replaced)),
    );
    return;
  }
  switch (outcome) {
    case SaveBusy():
      showMTNotice(context, message: l.desktopAssistantSaveBusy);
    case SaveChanged():
      showMTNotice(context, message: l.desktopAssistantSaveChanged);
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
