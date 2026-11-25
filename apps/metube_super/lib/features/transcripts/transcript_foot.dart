import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/hear_source.dart';
import 'manage/manage_delete.dart';
import 'transcripts_state.dart';

/// Under the transcript the sheet shows: what a phone heard keeps its own
/// line and deletion (with its translation); any other is deleted with
/// what was made from it, on every synced device, as the "manage
/// transcripts" page deletes one.
class TranscriptFoot extends ConsumerWidget {
  const TranscriptFoot({super.key, required this.shown, required this.onGone});

  final Transcript shown;

  /// Closes the sheet once the transcript it shows is gone.
  final VoidCallback onGone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (shown.approxTiming) return HeardSource(shown: shown, onGone: onGone);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: MTThemeX.of(context).palette.err,
          padding: EdgeInsets.zero,
        ),
        onPressed: () => unawaited(_delete(context, ref)),
        icon: const MTIcon(MTIcons.trash, size: 16),
        label: Text(context.mtl.transcriptsManageDeleteOne),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final store = await ref.read(transcriptStoreProvider.future);
    final all = await store.entries().toList();
    final name = TranscriptStore.nameFor(shown.canonicalUrl, shown.language);
    final entry = all.where((e) => e.name == name).firstOrNull;
    if (entry == null || !context.mounted) return;
    final before = all.length;
    await confirmAndDelete(context, ref, TranscriptCensus.of(all), [entry]);
    // The sheet holds the transcripts it opened with: once this one went,
    // it closes rather than show what is no longer kept.
    final after = await store.entries().length;
    if (after < before) onGone();
  }
}
