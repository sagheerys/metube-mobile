import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';

import '../transcripts_data.dart';
import '../library_data.dart';
import 'speech_queue.dart';
import 'speech_settings.dart';

/// Queues each clip that arrives with no transcript, when the user chose
/// "every new clip without a transcript". Watched by the shell.
///
/// Only clips that arrive while the app is open, after the library was
/// first read: the clips already there are the user's to ask for, since a
/// whole library at twice its length would occupy the computer for days.
/// A clip whose platform gave subtitles is never queued, nor one found
/// silent before.
final speechNewClipsProvider = Provider<void>((ref) {
  // Keeps the queue alive from start-up, so clips left waiting by the last
  // session go on without the settings page being opened. A listen, not a
  // watch: its progress must not rebuild anything here.
  ref.listen(speechQueueProvider, (_, _) {});
  Set<String>? known;
  ref.listen<AsyncValue<List<LibraryItem>>>(libraryItemsProvider, (_, next) {
    final items = next.valueOrNull;
    if (items == null) return;
    final urls = {for (final i in items) i.canonicalUrl};
    final before = known;
    known = urls;
    if (before == null) return;
    final settings = ref.read(speechSettingsProvider);
    if (!settings.on || settings.when != SpeechWhen.newClips) return;
    for (final item in items) {
      if (before.contains(item.canonicalUrl)) continue;
      unawaited(_queueIfBare(ref, item));
    }
  }, fireImmediately: true);
});

Future<void> _queueIfBare(Ref ref, LibraryItem item) async {
  final queue = ref.read(speechQueueProvider);
  final url = item.canonicalUrl;
  if (queue.silent.contains(url) || queue.taskOf(url) != null) return;
  final store = ref.read(transcriptStoreProvider);
  if (store == null) return;
  if ((await store.readFor(url)).isNotEmpty) return;
  // Reads the subtitles the server saved beside the file, if any, and
  // keeps them: those come first.
  final found = await ref.read(
    transcriptForProvider((
      canonicalUrl: url,
      serverFilename: item.serverFilename,
    )).future,
  );
  if (found != null) return;
  await ref.read(speechQueueProvider.notifier).add(item);
}
