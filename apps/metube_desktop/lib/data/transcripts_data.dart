import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart' show TextSources, TranscriptsGone;
import 'package:mt_transcripts/mt_transcripts.dart';

import '../di.dart';
import 'ai/privacy_data.dart' show aiMadeProvider;
import 'appearance_data.dart';
import 'library_data.dart';
import 'sync_data.dart';
import 'text_sources_data.dart';

/// The transcripts on this computer, in `%APPDATA%\MeTube Ember\transcripts\`
/// and in the phone's format, so an exported bundle reads the same here.
/// Overridden in main; null (tests) means none.
final transcriptStoreProvider = Provider<TranscriptStore?>((ref) => null);

/// Every transcript on this computer, searchable by what was said. Built
/// from the files the first time a search asks for it, then kept current
/// by [keepTranscript], so a search never reads the whole folder twice.
final transcriptIndexProvider = FutureProvider<TranscriptIndex>((ref) async {
  final index = TranscriptIndex();
  // A moment found in two sources is shown from the one the user chose.
  // Read from a copy kept current, so a new choice does not rebuild the
  // index from the files.
  final chosen = <String, String>{};
  index.chosenSource = (url, language) =>
      chosen[TextSources.keyOf(url, language)];
  ref.listen(chosenSourcesProvider, (_, next) {
    if (next.valueOrNull case final now?) {
      chosen
        ..clear()
        ..addAll(now);
    }
  }, fireImmediately: true);
  final store = ref.watch(transcriptStoreProvider);
  if (store == null) return index;
  await for (final transcript in store.readAll()) {
    index.add(transcript);
  }
  return index;
});

/// Writes [transcript] and adds it to the search index. One this
/// computer [fetched] from the server also goes to the sync folder, if
/// sync is on; one read from a file or another device does not, so every
/// transcript there stays a single copy.
Future<void> keepTranscript(
  Ref ref,
  TranscriptStore store,
  Transcript transcript, {
  bool fetched = false,
}) async {
  await store.write(transcript);
  noteTranscript(ref, transcript);
  if (fetched) unawaited(ref.read(emberSyncProvider).publish(transcript));
}

/// Counts the transcripts kept this session, for work that waits on a
/// clip's text arriving (a folder's "summarise every new clip").
final transcriptArrivalsProvider = StateProvider<int>((ref) => 0);

/// Adds a transcript already on disk to the search index when the index is
/// built. One still being built is started again, since it may have read
/// the folder before this file was in it.
void noteTranscript(Ref ref, Transcript transcript) {
  ref.read(transcriptArrivalsProvider.notifier).state++;
  if (!ref.exists(transcriptIndexProvider)) return;
  final index = ref.read(transcriptIndexProvider);
  if (index.valueOrNull case final built?) {
    built.add(transcript);
  } else {
    ref.invalidate(transcriptIndexProvider);
  }
}

/// The transcripts the user deleted, so no device keeps or fetches them
/// back by itself.
final transcriptsGoneProvider = Provider(
  (ref) => TranscriptsGone(
    store: ref.watch(keyValueStoreProvider),
    mutex: ref.watch(prefsMutexProvider),
  ),
);

/// Which clip's transcript to show: its key, and its file on the server,
/// beside which the server keeps the subtitles it downloaded.
typedef TranscriptKey = ({String canonicalUrl, String? serverFilename});

/// The transcript of one clip, in the reader's language when there is a
/// choice.
///
/// **Read from this computer first; failing that, once from the server**:
/// a clip whose subtitles the server saved beside it (a `.vtt` next to the
/// file, as the phone's backfill reads them) is fetched the first time it
/// plays, then kept. Kept for the session too, so a clip with none is not
/// asked about again on every play.
final transcriptForProvider = FutureProvider.family<Transcript?, TranscriptKey>(
  (ref, key) async {
    final store = ref.watch(transcriptStoreProvider);
    if (store == null) return null;
    final own = readerLanguages(ref.watch(appearanceProvider).locale);
    // The language picked for this clip comes first: the side panel and
    // the reading room show the same text.
    final languages = {
      ?ref.watch(readingLanguageProvider(key.canonicalUrl)),
      ...own,
    }.toList();
    final chosen = await ref.watch(chosenSourcesProvider.future);
    final preferAi = await ref.watch(preferAiTextProvider.future);
    final stored = await store.readFor(key.canonicalUrl);
    if (_pick(stored, languages) case final kept?) {
      return shownOf(
        stored.where((t) => t.language == kept.language),
        chosen: chosen,
        preferAi: preferAi,
      );
    }
    // Speech is written down in the language spoken, and only when the
    // user asked: one in another language is shown, or the clip would
    // offer to transcribe itself again right after it was done.
    if (stored.where((t) => t.isSpeech).firstOrNull case final spoken?) {
      return spoken;
    }

    final api = ref.watch(apiClientProvider);
    final filename = key.serverFilename;
    if (api == null || filename == null) return null;
    final reader = SidecarReader(api);
    // A transcript the user deleted is not read back from the server's
    // file by itself; "fetch it again" does that.
    final gone = await ref.read(transcriptsGoneProvider).since();
    for (final language in own) {
      if (gone.containsKey(
        TranscriptStore.nameFor(key.canonicalUrl, language),
      )) {
        continue;
      }
      final result = await reader.read(
        canonicalUrl: key.canonicalUrl,
        filename: filename,
        language: language,
      );
      if (result.outcome == SidecarOutcome.failed) return null;
      if (result.transcript case final found?) {
        await keepTranscript(ref, store, found, fetched: true);
        return found;
      }
    }
    return null;
  },
);

/// Every transcript this computer keeps for one clip: each language in
/// each of its sources.
final clipSourcesProvider = FutureProvider.family<List<Transcript>, String>((
  ref,
  canonicalUrl,
) async {
  final store = ref.watch(transcriptStoreProvider);
  if (store == null) return const [];
  return store.readFor(canonicalUrl);
});

/// One transcript for each language this computer keeps for one clip, in
/// the source shown for it, for the reading room's choice between them.
final transcriptLanguagesProvider =
    FutureProvider.family<List<Transcript>, String>((ref, canonicalUrl) async {
      final all = await ref.watch(clipSourcesProvider(canonicalUrl).future);
      final chosen = await ref.watch(chosenSourcesProvider.future);
      final preferAi = await ref.watch(preferAiTextProvider.future);
      return SourceChoice.pickEach(
        all,
        chosenFor: (language) =>
            chosen[TextSources.keyOf(canonicalUrl, language)],
        preferAi: preferAi,
      );
    });

/// The language the reader chose for a clip's transcript; null takes the
/// reader's own, then English.
final readingLanguageProvider = StateProvider.family<String?, String>(
  (ref, canonicalUrl) => null,
);

/// Deletes what this computer wrote down from one clip's speech, here, in
/// the sync folder and on the other devices. Subtitles and translations
/// stay: only the speech model can hear a clip wrong, and the clip can be
/// transcribed again.
Future<void> removeSpeech(WidgetRef ref, String canonicalUrl) async {
  final store = ref.read(transcriptStoreProvider);
  if (store == null) return;
  final spoken = [
    for (final t in await store.readFor(canonicalUrl))
      if (t.isSpeech) t,
  ];
  // Marked first, so the other devices drop the copies they took of it.
  await ref.read(transcriptsGoneProvider).mark([
    for (final t in spoken) TranscriptStore.nameOf(t),
  ]);
  await store.removeWhere((t) => t.canonicalUrl == canonicalUrl && t.isSpeech);
  for (final t in spoken) {
    await ref.read(emberSyncProvider).unpublish(t);
  }
  ref
    ..invalidate(transcriptForProvider)
    ..invalidate(clipSourcesProvider(canonicalUrl))
    ..invalidate(transcriptIndexProvider)
    ..invalidate(aiMadeProvider);
}

/// The reader's language first, then English, which most clips have. The
/// reader's is **the one chosen in Appearance**, else Windows': with
/// Windows in English and the app in Arabic, the Arabic transcript came
/// second.
List<String> readerLanguages(String? chosen) {
  final own = chosen ?? PlatformDispatcher.instance.locale.languageCode;
  return {own, 'en'}.toList();
}

/// The transcript in the first of [languages] there is one for. Null when
/// only other languages are kept: one is never put in front of the reader
/// unasked (owner's decision 2026-11-04), so the server is asked for the
/// reader's own instead, and the reading room still offers the rest.
Transcript? _pick(List<Transcript> all, List<String> languages) {
  for (final language in languages) {
    for (final t in all) {
      if (t.language == language ||
          Transcript.baseLanguage(t.language) == language) {
        return t;
      }
    }
  }
  return null;
}
