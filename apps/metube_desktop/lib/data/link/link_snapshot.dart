import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../ai/card_data.dart';
import '../ai/privacy_data.dart';
import '../library_data.dart';
import '../lists_data.dart';
import '../screen/screen_data.dart';
import '../text_sources_data.dart';
import '../transcripts_data.dart';
import 'link_servers.dart';
import 'link_settings.dart';

/// Ember's data folder (`%APPDATA%\MeTube Ember`), where the snapshot goes
/// and where the companion looks by default. Null in tests that do not
/// write one.
final linkDataFolderProvider = Provider<Directory?>((ref) => null);

/// The library as the link sees it, before the scope is applied: each clip
/// with its tags, the playlists it is in, and the transcript files on disk.
/// Null until the library and the transcript index have loaded.
final linkEntriesProvider = FutureProvider<List<LibraryEntry>?>((ref) async {
  final items = ref.watch(libraryItemsProvider).valueOrNull;
  final playlists = ref.watch(playlistsProvider).valueOrNull;
  final hasStore = ref.watch(transcriptStoreProvider) != null;
  final index = ref.watch(transcriptIndexProvider).valueOrNull;
  if (items == null || playlists == null || (hasStore && index == null)) {
    return null;
  }
  final folder = ref.watch(linkDataFolderProvider);
  final onDisk = folder == null
      ? const <String>{}
      : await _transcriptFiles(Directory('${folder.path}/transcripts'));
  final screenDir = ref.watch(screenStoreProvider)?.root;
  // Until the cards are read, the clips go without them: a summary is
  // extra, unlike the library itself.
  final cards = ref.watch(cardUrlsProvider).valueOrNull ?? const {};
  final chosen = ref.watch(chosenSourcesProvider).valueOrNull ?? const {};
  final preferAi = ref.watch(preferAiTextProvider).valueOrNull ?? false;
  // The source the user reads comes first in each language: the companion
  // takes the first transcript of a language it is asked for.
  List<Transcript> shownFirst(String url) {
    final all = index?.transcriptsFor(url) ?? const <Transcript>[];
    final shown = SourceChoice.pickEach(
      all,
      chosenFor: (language) => chosen[TextSources.keyOf(url, language)],
      preferAi: preferAi,
    );
    return [...shown, ...all.where((t) => !shown.contains(t))];
  }

  return linkEntries(
    items: items,
    playlists: playlists,
    transcriptsOf: shownFirst,
    filesOnDisk: onDisk,
    screenFilesOnDisk: screenDir == null
        ? const {}
        : await _transcriptFiles(screenDir),
    cardUrls: cards,
    cardLanguage: ref.watch(cardLanguageProvider),
  );
});

/// Builds the link's view of [items]. A transcript is listed under the name
/// its file really has, so the companion opens it without ever listing the
/// folder; one whose file is gone is left out. Screen text likewise, and
/// the card in [cardLanguage] of each clip in [cardUrls].
List<LibraryEntry> linkEntries({
  required List<LibraryItem> items,
  required List<SavedPlaylist> playlists,
  required List<Transcript> Function(String canonicalUrl) transcriptsOf,
  required Set<String> filesOnDisk,
  Set<String> screenFilesOnDisk = const {},
  Set<String> cardUrls = const {},
  String cardLanguage = 'en',
}) {
  final listsOf = <String, List<String>>{};
  for (final list in playlists) {
    for (final entry in list.items) {
      (listsOf[entry.canonicalUrl] ??= []).add(list.name);
    }
  }
  return [
    for (final item in items)
      LibraryEntry(
        canonicalUrl: item.canonicalUrl,
        title: item.title,
        platform: item.platform.label,
        channel: item.uploader,
        folder: item.topFolder,
        duration: item.duration,
        addedAt: item.timestamp,
        tags: item.tags,
        playlists: listsOf[item.canonicalUrl] ?? const [],
        transcripts: [
          for (final t in transcriptsOf(item.canonicalUrl))
            if (TranscriptStore.namesFor(
                  item.canonicalUrl,
                  t.language,
                  source: t.source,
                ).where(filesOnDisk.contains).firstOrNull
                case final file?)
              SnapshotTranscript(
                language: t.language,
                source: t.source,
                file: file,
              ),
        ],
        screenFile: switch (TranscriptStore.nameFor(
          item.canonicalUrl,
          'screen',
        )) {
          final name when screenFilesOnDisk.contains(name) => name,
          _ => null,
        },
        cardFile: cardUrls.contains(item.canonicalUrl)
            ? ArtifactId(
                ClipCard.kind,
                item.canonicalUrl,
                cardLanguage,
              ).fileName
            : null,
        localFile: item.localPath,
      ),
  ];
}

Future<Set<String>> _transcriptFiles(Directory dir) async {
  try {
    if (!await dir.exists()) return const {};
    return {
      await for (final e in dir.list())
        if (e is File) e.uri.pathSegments.last,
    };
  } on FileSystemException {
    return const {};
  }
}

/// How much of the library the current choice shares, for the line under
/// it ("214 of 825 clips; 187 of them have a transcript to read").
class LinkReach {
  const LinkReach({
    required this.shared,
    required this.total,
    required this.withText,
  });
  final int shared;
  final int total;
  final int withText;
}

final linkReachProvider = Provider<LinkReach?>((ref) {
  final entries = ref.watch(linkEntriesProvider).valueOrNull;
  if (entries == null) return null;
  final private = ref.watch(aiPrivateProvider).valueOrNull;
  final snapshot = buildSnapshot(
    entries: entries,
    scope: ref.watch(linkSettingsProvider.select((s) => s.scope)),
    privateFolders: private?.folders ?? const {},
    privateTags: private?.tags ?? const {},
    serverHosts: ref.watch(linkServerHostsProvider),
    now: DateTime.now(),
  );
  return LinkReach(
    shared: snapshot.clips.length,
    total: entries.length,
    withText: snapshot.clips.where((c) => c.transcripts.isNotEmpty).length,
  );
});

/// How the writer reaches the shared files; a test holds a write back
/// with it, to stop reading while one is under way.
final linkFilesProvider = Provider<LinkFiles Function(Directory folder)>(
  (ref) => LinkFiles.new,
);

/// Keeps the snapshot on disk in step with the library and the choice:
/// rewritten when either changes, removed when reading is off. Watched by
/// the shell for as long as the window lives.
final linkSnapshotWriterProvider = Provider<void>((ref) {
  final folder = ref.watch(linkDataFolderProvider);
  if (folder == null) return;
  final files = ref.watch(linkFilesProvider)(folder);
  final settings = ref.watch(linkSettingsProvider);
  final last = ref.read(_lastWrittenProvider);
  // "Stop all AI" stops the assistant's reading too.
  if (!settings.on || ref.watch(aiOffProvider)) {
    last
      ..text = null
      ..stops += 1;
    // After any write already under way, or that write would bring the
    // snapshot back once it was removed.
    last.after(files.remove);
    return;
  }
  final entries = ref.watch(linkEntriesProvider).valueOrNull;
  final private = ref.watch(aiPrivateProvider);
  // Until the library and the private list have loaded, the last snapshot
  // stands: written early, it could hold a clip that is private.
  if (entries == null || !private.hasValue) return;
  final snapshot = buildSnapshot(
    entries: entries,
    scope: settings.scope,
    privateFolders: private.requireValue.folders,
    privateTags: private.requireValue.tags,
    serverHosts: ref.watch(linkServerHostsProvider),
    now: DateTime.now().toUtc(),
    prepare: settings.prepare,
    save: settings.save,
    point: settings.point,
    summaryLanguage: ref.watch(cardLanguageProvider),
  );
  // The library is polled; most changes touch nothing the link shows.
  final text = LibrarySnapshot(
    writtenAt: DateTime.utc(2000),
    clips: snapshot.clips,
    prepare: snapshot.prepare,
    save: snapshot.save,
    point: snapshot.point,
    summaryLanguage: snapshot.summaryLanguage,
  ).encode();
  if (text == last.text) return;
  // A burst of changes (a sync, a tag edit) writes once.
  final stops = last.stops;
  final timer = Timer(_settle, () {
    last.after(
      () async {
        // Reading was turned off since: the snapshot stays removed.
        if (last.stops != stops) return;
        await files.write(snapshot);
        // Stopped while it was written: the removal queued behind it takes
        // the file away, so the next start writes it again.
        if (last.stops == stops) last.text = text;
      },
      onError: (e) {
        unawaited(
          ref
              .read(loggerProvider)
              .log(
                'snapshot not written: ${e.message}',
                level: LogLevel.warn,
                tag: 'link',
              ),
        );
      },
    );
  });
  ref.onDispose(timer.cancel);
});

const _settle = Duration(milliseconds: 600);

class _LastWritten {
  String? text;

  /// How many times reading was turned off, for a write asked before to
  /// see it.
  var stops = 0;
  Future<void> _queue = Future.value();

  /// Writes and removals one after another, never side by side.
  void after(
    Future<void> Function() step, {
    void Function(FileSystemException e)? onError,
  }) {
    _queue = _queue.then((_) async {
      try {
        await step();
      } on FileSystemException catch (e) {
        onError?.call(e);
      }
    });
  }
}

final _lastWrittenProvider = Provider((ref) => _LastWritten());
