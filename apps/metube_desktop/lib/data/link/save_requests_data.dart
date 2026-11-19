import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import '../../di.dart';
import '../library_data.dart';
import '../lists_data.dart';
import 'link_settings.dart';
import 'link_snapshot.dart';
import 'save_pending.dart';

/// The folder the companion writes save requests into.
final saveRequestsProvider = Provider<SaveRequests?>((ref) {
  final folder = ref.watch(linkDataFolderProvider);
  return folder == null ? null : SaveRequests(folder);
});

/// The ids of the clips in the link scope, as the snapshot holds them.
/// Null until the library has loaded.
final linkScopeIdsProvider = Provider<Set<String>?>((ref) {
  final entries = ref.watch(linkEntriesProvider).valueOrNull;
  if (entries == null) return null;
  return {
    for (final c in buildSnapshot(
      entries: entries,
      scope: ref.watch(linkSettingsProvider.select((s) => s.scope)),
      now: DateTime.now(),
    ).clips)
      c.id,
  };
});

final pendingSavesProvider = NotifierProvider<PendingSaves, List<PendingSave>>(
  PendingSaves.new,
);

/// The save requests a linked assistant wrote, waiting for the user on the
/// link page. Watched by the shell for as long as the window lives.
///
/// Requests come from a folder any program on the computer can write to,
/// so nothing in one is trusted: the switch must be on, each clip in the
/// scope, and nothing is saved until the user accepts it here. Turning
/// saving off drops every request unread.
class PendingSaves extends Notifier<List<PendingSave>> {
  static const _tick = Duration(seconds: 2);

  Timer? _timer;
  bool _polling = false;
  List<SaveRequest> _read = const [];

  @override
  List<PendingSave> build() {
    final files = ref.watch(saveRequestsProvider);
    ref.onDispose(() => _timer?.cancel());
    if (files == null) return const [];
    ref.listen(linkSettingsProvider.select((s) => s.on && s.save), (
      _,
      allowed,
    ) {
      if (allowed) return;
      _read = const [];
      state = const [];
      unawaited(files.removeAll());
    });
    // The library, the lists and the scope decide what a request shows.
    ref.listen(libraryItemsProvider, (_, _) => _show());
    ref.listen(playlistsProvider, (_, _) => _show());
    ref.listen(linkScopeIdsProvider, (_, _) => _show());
    _timer = Timer.periodic(_tick, (_) => unawaited(_poll(files)));
    Future.microtask(() => _poll(files));
    return const [];
  }

  bool get _allowed {
    final s = ref.read(linkSettingsProvider);
    return s.on && s.save;
  }

  Future<void> _poll(SaveRequests files) async {
    if (_polling) return;
    _polling = true;
    try {
      if (!_allowed) {
        // Off, a request is no one's to grant.
        if (await files.waiting() > 0) await files.removeAll();
        return;
      }
      await files.removeBad();
      final read = await files.list();
      if (!_same(read, _read)) {
        _read = read;
        _show();
      }
    } finally {
      _polling = false;
    }
  }

  static bool _same(List<SaveRequest> a, List<SaveRequest> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i].id == b[i].id].every((x) => x);

  void _show() {
    final items = ref.read(libraryItemsProvider).valueOrNull;
    final lists = ref.read(playlistsProvider).valueOrNull;
    final scope = ref.read(linkScopeIdsProvider);
    if (items == null || lists == null || scope == null) return;
    final shown = resolveSaves(
      _read,
      items: items,
      playlists: lists,
      inScope: scope,
    );
    // A request with no clip left in the scope has nothing to show.
    final files = ref.read(saveRequestsProvider);
    for (final r in _read) {
      if (!shown.any((s) => s.id == r.id)) unawaited(files?.remove(r.id));
    }
    state = shown;
  }

  /// Declines [id]: its file goes and nothing is saved.
  Future<void> decline(String id) async {
    await ref.read(saveRequestsProvider)?.remove(id);
    _drop(id);
  }

  /// Saves [id], or only the clips of it in [only] when given.
  Future<SaveOutcome> accept(String id, {Set<String>? only}) async {
    final files = ref.read(saveRequestsProvider);
    final p = state.where((s) => s.id == id).firstOrNull;
    if (files == null || p == null || !_allowed) return const SaveGone();
    final adds = [
      for (final i in p.adds)
        if (only == null || only.contains(i.canonicalUrl)) i,
    ];
    final SaveDone done;
    if (p.isTag) {
      final tags = ref.read(tagsIndexProvider);
      if (!p.tagExists &&
          adds.isNotEmpty &&
          (await tags.allTagsWithCounts()).length >= MTConstants.maxTags) {
        return const SaveTagLimit();
      }
      for (final i in adds) {
        if (!(await tags.tagsOf(i.canonicalUrl)).contains(p.request.name)) {
          await tags.toggleTag(i.canonicalUrl, p.request.name);
        }
      }
      ref.invalidate(libraryItemsProvider);
      done = SaveDone(added: adds.length);
    } else {
      final store = ref.read(playlistsStoreProvider);
      final entries = [
        for (final i in adds) toPlaylistEntry(toPlaylistItem(i)),
      ];
      final existing = await store.byName(p.request.name);
      final String listId;
      if (existing != null) {
        listId = existing.id;
        // The store skips a clip the list holds already.
        await store.addItems(listId, entries);
      } else {
        listId = (await store.create(p.request.name, items: entries)).id;
      }
      ref.invalidate(playlistsProvider);
      done = SaveDone(added: adds.length, playlistId: listId);
    }
    await files.remove(id);
    _drop(id);
    unawaited(
      ref
          .read(loggerProvider)
          .log(
            'save request accepted: ${p.request.kind.name}, '
            '${adds.length} clips',
            tag: 'link',
          ),
    );
    return done;
  }

  /// Accepts every request, each whole: none replaces anything.
  Future<List<SaveOutcome>> acceptAll() async => [
    for (final p in [...state]) await accept(p.id),
  ];

  void _drop(String id) {
    _read = [..._read.where((r) => r.id != id)];
    state = [...state.where((s) => s.id != id)];
  }
}
