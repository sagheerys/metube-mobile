import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import '../../features/library/selection.dart';
import '../ai/privacy_data.dart';
import 'link_settings.dart';
import 'link_snapshot.dart';

/// The clip in the player, by its canonical URL; null when none is, or
/// where there is no player (tests that do not make one).
final linkPlayingProvider = StreamProvider<String?>((ref) async* {
  final player = ref.watch(playerProvider);
  yield player.state.current?.canonicalUrl;
  yield* player.states.map((s) => s.current?.canonicalUrl).distinct();
});

/// The ids of the clips in [chosen] (canonical URLs, in the order chosen)
/// that the link shares: in [scope], and in no private folder and with no
/// private tag. The same rule as the snapshot, applied by the same code, so
/// the choice never names a clip the snapshot leaves out.
List<String> linkChosenIds({
  required List<LibraryEntry> entries,
  required Iterable<String> chosen,
  required LinkScope scope,
  Set<String> privateFolders = const {},
  Set<String> privateTags = const {},
}) {
  final byUrl = {for (final e in entries.reversed) e.canonicalUrl: e};
  final shared = buildSnapshot(
    entries: [for (final url in chosen) ?byUrl[url]],
    scope: scope,
    privateFolders: privateFolders,
    privateTags: privateTags,
    // Only the ids are kept from it, never a clip's link, so no server
    // address can be carried from here.
    serverHosts: const {},
    now: DateTime.utc(2000),
  );
  return [for (final c in shared.clips) c.id];
}

/// How the writer reaches the shared files; a test can hold a write.
final pointFilesProvider = Provider<PointFiles?>((ref) {
  final folder = ref.watch(linkDataFolderProvider);
  return folder == null ? null : PointFiles(folder);
});

/// Keeps the user's choice on disk for the assistant to read: the clips
/// selected in the library, or the clip playing when none is, written while
/// the link is on and removed when nothing shared is chosen or the link
/// turns off. Listened to by the link's workers for as long as the window
/// lives.
final linkSelectionWriterProvider = Provider<void>((ref) {
  final files = ref.watch(pointFilesProvider);
  if (files == null) return;
  final queue = ref.read(_chosenQueueProvider);
  final on =
      ref.watch(linkSettingsProvider.select((s) => s.on)) &&
      !ref.watch(aiOffProvider);
  final entries = ref.watch(linkEntriesProvider).valueOrNull;
  final private = ref.watch(aiPrivateProvider);
  // Until the library and the private list have loaded, nothing can be
  // checked: a choice left by the last run goes rather than stand unchecked.
  if (!on || entries == null || !private.hasValue) {
    queue.remove(files);
    return;
  }
  final selected = ref.watch(librarySelectionProvider.select((s) => s.urls));
  final playing = ref.watch(linkPlayingProvider).valueOrNull;
  final from = selected.isNotEmpty
      ? SelectedFrom.selection
      : SelectedFrom.player;
  final ids = linkChosenIds(
    entries: entries,
    chosen: selected.isNotEmpty ? selected : [?playing],
    scope: ref.watch(linkSettingsProvider.select((s) => s.scope)),
    privateFolders: private.requireValue.folders,
    privateTags: private.requireValue.tags,
  );
  if (ids.isEmpty) {
    queue.remove(files);
    return;
  }
  final key = '${from.name} ${ids.join(' ')}';
  if (key == queue.written) return;
  // A run of Shift-clicks writes once.
  final timer = Timer(_settle, () {
    final kept = ids.take(PointLimits.maxSelected).toList();
    queue.write(
      files,
      SelectedClips(
        writtenAt: DateTime.now().toUtc(),
        from: from,
        clips: kept,
        truncated: kept.length < ids.length,
      ),
      key,
      onError: (e) => unawaited(
        ref
            .read(loggerProvider)
            .log(
              'chosen clips not written: ${e.message}',
              level: LogLevel.warn,
              tag: 'link',
            ),
      ),
    );
  });
  ref.onDispose(timer.cancel);
});

const _settle = Duration(milliseconds: 300);

/// Writes and removals of the choice one after another, never side by
/// side, or a removal could land before a write asked for earlier and
/// leave a choice the user let go of.
class _ChosenQueue {
  String? written;
  Future<void> _queue = Future.value();

  void write(
    PointFiles files,
    SelectedClips s,
    String key, {
    void Function(FileSystemException e)? onError,
  }) {
    written = key;
    _run(() => files.writeSelected(s), onError);
  }

  void remove(PointFiles files) {
    if (written == null && !_unknown) return;
    written = null;
    _unknown = false;
    _run(files.removeSelected, null);
  }

  /// At start the file may hold a choice from the last run, so the first
  /// removal always goes to the disk.
  bool _unknown = true;

  void _run(
    Future<void> Function() step,
    void Function(FileSystemException e)? onError,
  ) {
    _queue = _queue.then((_) async {
      try {
        await step();
      } on FileSystemException catch (e) {
        onError?.call(e);
      }
    });
  }
}

final _chosenQueueProvider = Provider((ref) => _ChosenQueue());
