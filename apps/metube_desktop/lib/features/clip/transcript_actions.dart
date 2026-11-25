import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/appearance_data.dart';
import '../../data/library_data.dart';
import '../../data/transcripts_data.dart';
import '../screen/screen_switch.dart';
import '../settings/manage/manage_delete.dart';

/// Under the transcript the side panel shows: deleting it. Speech keeps
/// its own words, since it can be written down again here; any other is
/// deleted with what was made from it, on every synced device, as the
/// "manage transcripts" page deletes one.
class TranscriptAction extends ConsumerWidget {
  const TranscriptAction({super.key, required this.transcript});

  final Transcript transcript;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (transcript.isSpeech) {
      return SpeechDeleteLink(canonicalUrl: transcript.canonicalUrl);
    }
    return MTLinkButton(
      label: context.mtl.transcriptsManageDeleteOne,
      icon: MTIcons.trash,
      danger: true,
      onPressed: () => unawaited(_delete(context, ref)),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final store = ref.read(transcriptStoreProvider);
    if (store == null) return;
    final all = await store.entries().toList();
    final name = TranscriptStore.nameFor(
      transcript.canonicalUrl,
      transcript.language,
    );
    final entry = all.where((e) => e.name == name).firstOrNull;
    if (entry == null || !context.mounted) return;
    await confirmAndDelete(context, ref, TranscriptCensus.of(all), [entry]);
  }
}

/// The reader's languages the user deleted from one clip: nothing fetches
/// them on its own, so the clip offers to.
final goneLanguagesProvider = FutureProvider.autoDispose
    .family<List<String>, String>((ref, canonicalUrl) async {
      final since = await ref.watch(transcriptsGoneProvider).since();
      return TranscriptsEverywhere.goneLanguages(
        since,
        canonicalUrl,
        readerLanguages(ref.watch(appearanceProvider).locale),
      );
    });

/// Over a clip with no transcript whose text the user deleted: why
/// nothing came by itself, and "fetch it again" from the server's file.
class RefetchOffer extends ConsumerWidget {
  const RefetchOffer({super.key, required this.canonicalUrl});

  final String canonicalUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gone = ref.watch(goneLanguagesProvider(canonicalUrl)).valueOrNull;
    final filename = _filenameOf(ref);
    if (gone == null || gone.isEmpty || filename == null) {
      return const SizedBox.shrink();
    }
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l.transcriptRefetchHint,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: p.ink2),
          ),
          MTLinkButton(
            label: l.transcriptRefetch,
            icon: MTIcons.refresh,
            onPressed: () => unawaited(_fetch(context, ref, gone, filename)),
          ),
        ],
      ),
    );
  }

  String? _filenameOf(WidgetRef ref) {
    final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
    for (final item in items) {
      if (item.canonicalUrl == canonicalUrl) return item.serverFilename;
    }
    return null;
  }

  /// The deletions are lifted, then the clip's transcript is read again,
  /// which goes to the server's file now that nothing holds it back. The
  /// app's container, not this widget's ref: the transcript arriving
  /// replaces this offer before the last step.
  Future<void> _fetch(
    BuildContext context,
    WidgetRef ref,
    List<String> languages,
    String filename,
  ) async {
    final app = ProviderScope.containerOf(context, listen: false);
    // Above the page, so it is still there to say how it went.
    final host = Navigator.of(context).context;
    final l = context.mtl;
    await TranscriptsEverywhere.allowAgain(
      canonicalUrl,
      languages,
      app.read(transcriptsGoneProvider),
    );
    app
      ..invalidate(goneLanguagesProvider(canonicalUrl))
      ..invalidate(transcriptForProvider);
    final found = await app.read(
      transcriptForProvider((
        canonicalUrl: canonicalUrl,
        serverFilename: filename,
      )).future,
    );
    app.invalidate(transcriptIndexProvider);
    if (!host.mounted) return;
    showMTNotice(
      host,
      message: found == null
          ? l.transcriptRefetchNone
          : l.transcriptRefetchDone,
    );
  }
}
