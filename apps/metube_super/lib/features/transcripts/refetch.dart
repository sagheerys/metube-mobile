import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart' show UrlKit;
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'sidecar_backfill.dart';
import 'transcripts_state.dart';

/// The languages a clip is kept in that the user deleted from it: nothing
/// fetches them on its own, so its menu offers to.
final goneLanguagesProvider = FutureProvider.autoDispose
    .family<List<String>, String>((ref, canonicalUrl) async {
      ref.watch(transcriptsRevisionProvider);
      final since = await ref.watch(transcriptsGoneProvider).since();
      return TranscriptsEverywhere.goneLanguages(
        since,
        canonicalUrl,
        ref.read(transcriptsServiceProvider).languages,
      );
    });

/// "Fetch it again" for [item] in [languages]: the deletions are lifted,
/// then the server's subtitle file beside the clip is read, and for a
/// YouTube clip without one the server is asked for its words, as before
/// an add. Returns how many transcripts came back. Given the app's
/// container, not a widget's ref: the menu that asked closes first.
Future<int> refetchTranscripts(
  ProviderContainer ref,
  LibraryItem item,
  List<String> languages,
) async {
  final url = item.canonicalUrl;
  await TranscriptsEverywhere.allowAgain(
    url,
    languages,
    ref.read(transcriptsGoneProvider),
  );
  final api = ref.read(sidecarApiProvider);
  if (api == null) return 0;
  final service = ref.read(transcriptsServiceProvider);
  var found = 0;
  if (item.serverFilename case final filename? when item.onServer) {
    final reader = SidecarReader(api);
    for (final language in languages) {
      final result = await reader.read(
        canonicalUrl: url,
        filename: filename,
        language: language,
      );
      if (result.transcript case final t?) {
        await service.save(t, fetched: true);
        found++;
      }
    }
  }
  if (found == 0 && UrlKit.youtubeVideoId(url) != null) {
    final fetcher = ref.read(captionsFetcherFactoryProvider)(api);
    for (final language in languages) {
      final result = await fetcher.fetch(url, language: language);
      if (result.transcript case final t?) {
        await service.save(t, fetched: true);
        found++;
      }
    }
  }
  ref.invalidate(goneLanguagesProvider(url));
  return found;
}

/// The clip menu's row for a clip whose transcript the user deleted.
class RefetchTile extends ConsumerWidget {
  const RefetchTile({super.key, required this.item, required this.host});

  final LibraryItem item;

  /// The screen under the menu, which outlives it and says how it went.
  final BuildContext host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gone = ref
        .watch(goneLanguagesProvider(item.canonicalUrl))
        .valueOrNull;
    if (gone == null || gone.isEmpty) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return ListTile(
      leading: MTIcon(MTIcons.refresh, color: p.ink2),
      title: Text(l.transcriptRefetch, style: text.bodyMedium),
      subtitle: Text(l.transcriptRefetchHint, style: text.bodySmall),
      onTap: () {
        final app = ProviderScope.containerOf(context, listen: false);
        Navigator.pop(context);
        unawaited(() async {
          final found = await refetchTranscripts(app, item, gone);
          if (!host.mounted) return;
          showMTSnack(
            host,
            found == 0 ? l.transcriptRefetchNone : l.transcriptRefetchDone,
            type: found == 0 ? MTSnackType.info : MTSnackType.success,
          );
        }());
      },
    );
  }
}
