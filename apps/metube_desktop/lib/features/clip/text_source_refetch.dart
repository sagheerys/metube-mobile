import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/library_data.dart';
import '../../data/transcripts_data.dart';

/// Keeps a transcript as a fetch from the server does, from outside a
/// provider: the menu that asked has closed, and only the app's container
/// is left.
final _keeperProvider = Provider<Future<void> Function(Transcript)>((ref) {
  return (t) async {
    final store = ref.read(transcriptStoreProvider);
    if (store != null) await keepTranscript(ref, store, t, fetched: true);
  };
});

/// "Fetch it again from the platform" for [item] in [language]: a deletion
/// of it is lifted, then the subtitle file the server keeps beside the
/// clip is read again and replaces the platform's text kept here. What a
/// model wrote in that language stays beside it. [host] says how it went.
Future<void> refetchPlatformText(
  ProviderContainer app,
  BuildContext host,
  LibraryItem item,
  String language,
) async {
  final l = host.mtl;
  final url = item.canonicalUrl;
  final api = app.read(apiClientProvider);
  final filename = item.serverFilename;
  Transcript? found;
  if (api != null && filename != null) {
    await TranscriptsEverywhere.allowAgain(url, [
      language,
    ], app.read(transcriptsGoneProvider));
    final result = await SidecarReader(api)
        .read(canonicalUrl: url, filename: filename, language: language);
    found = result.transcript;
    if (found != null) await app.read(_keeperProvider)(found);
  }
  app
    ..invalidate(clipSourcesProvider(url))
    ..invalidate(transcriptForProvider)
    ..invalidate(transcriptIndexProvider);
  if (!host.mounted) return;
  showMTNotice(
    host,
    message: found == null ? l.transcriptRefetchNone : l.transcriptRefetchDone,
  );
}
