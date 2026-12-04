import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import '../../di.dart';
import '../ai/card_data.dart';
import '../ai/privacy_data.dart';
import '../library_data.dart';
import '../lists_data.dart';
import 'link_servers.dart';
import 'link_settings.dart';
import 'link_snapshot.dart';
import 'save_pending.dart';
import 'save_summary_data.dart';
import 'save_translation_data.dart';

/// The folder the companion writes save requests into.
final saveRequestsProvider = Provider<SaveRequests?>((ref) {
  final folder = ref.watch(linkDataFolderProvider);
  return folder == null ? null : SaveRequests(folder);
});

/// The ids of the clips in the link scope, as the snapshot holds them:
/// private clips left out. Null until the library and the private list
/// have loaded.
final linkScopeIdsProvider = Provider<Set<String>?>((ref) {
  final entries = ref.watch(linkEntriesProvider).valueOrNull;
  final private = ref.watch(aiPrivateProvider).valueOrNull;
  if (entries == null || private == null) return null;
  return {
    for (final c in buildSnapshot(
      entries: entries,
      scope: ref.watch(linkSettingsProvider.select((s) => s.scope)),
      privateFolders: private.folders,
      privateTags: private.tags,
      serverHosts: ref.watch(linkServerHostsProvider),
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

  /// Counts each look at the requests: a summary is checked against files,
  /// and a look that finishes after a newer one must not undo it.
  int _looks = 0;

  @override
  List<PendingSave> build() {
    final files = ref.watch(saveRequestsProvider);
    ref.onDispose(() => _timer?.cancel());
    if (files == null) return const [];
    void drop() {
      _read = const [];
      state = const [];
      unawaited(files.removeAll());
    }

    ref.listen(linkSettingsProvider.select((s) => s.on && s.save), (
      _,
      allowed,
    ) {
      if (!allowed) drop();
    });
    // "Stop all AI" stops the assistant writing too, not only reading.
    ref.listen(aiOffProvider, (_, off) {
      if (off) drop();
    });
    // The library, the lists and the scope decide what a request shows;
    // the cards and the summaries being made, what a summary request does.
    // Once the change has gone through: a listener may be called while
    // the link's view of the library refreshes what it reads, and reading
    // the scope then would rebuild that view in the middle of it, which
    // Riverpod refuses (the window went grey).
    void again() => unawaited(Future.microtask(_show));
    ref.listen(libraryItemsProvider, (_, _) => again());
    ref.listen(playlistsProvider, (_, _) => again());
    ref.listen(linkScopeIdsProvider, (_, _) => again());
    ref.listen(cardUrlsProvider, (_, _) => again());
    ref.listen(cardLanguageProvider, (_, _) => again());
    ref.listen(
      cardJobsProvider.select(
        (jobs) => {
          for (final e in jobs.entries)
            if (e.value.busy) e.key,
        },
      ),
      (before, now) {
        if (!setEquals(before, now)) again();
      },
    );
    _timer = Timer.periodic(_tick, (_) => unawaited(_poll(files)));
    Future.microtask(() => _poll(files));
    return const [];
  }

  bool get _allowed {
    final s = ref.read(linkSettingsProvider);
    return s.on && s.save && !ref.read(aiOffProvider);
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
        await _show();
      }
    } finally {
      _polling = false;
    }
  }

  /// A translation keeps its id as its parts arrive, so its lines count.
  static bool _same(List<SaveRequest> a, List<SaveRequest> b) =>
      a.length == b.length &&
      [
        for (var i = 0; i < a.length; i++)
          a[i].id == b[i].id &&
              a[i].translation?.lines.length == b[i].translation?.lines.length,
      ].every((x) => x);

  Future<void> _show() async {
    final look = ++_looks;
    final items = ref.read(libraryItemsProvider).valueOrNull;
    final lists = ref.read(playlistsProvider).valueOrNull;
    final scope = ref.read(linkScopeIdsProvider);
    if (items == null || lists == null || scope == null) return;
    final read = _read;
    final byId = {for (final i in items) clipIdFor(i.canonicalUrl): i};
    final summaries = <String, SummaryCheck>{};
    final translations = <String, TranslationCheck>{};
    for (final r in read) {
      if (!r.ofOneClip) continue;
      final item = byId[r.clips.single];
      if (item == null || !scope.contains(r.clips.single)) continue;
      if (r.kind == SaveKind.translation) {
        if (await checkTranslation(ref, r, item) case final check?) {
          translations[r.id] = check;
        }
      } else if (await checkSummary(ref, r, item) case final check?) {
        summaries[r.id] = check;
      }
    }
    if (look != _looks) return;
    final shown = resolveSaves(
      read,
      items: items,
      playlists: lists,
      inScope: scope,
      summaries: summaries,
      translations: translations,
      busy: {
        for (final e in ref.read(cardJobsProvider).entries)
          if (e.value.busy) e.key,
      },
    );
    // A request with no clip left in the scope has nothing to show.
    final files = ref.read(saveRequestsProvider);
    for (final r in read) {
      if (!shown.any((s) => s.id == r.id)) unawaited(files?.remove(r.id));
    }
    state = shown;
  }

  /// Declines [id]: its file goes and nothing is saved.
  Future<void> decline(String id) async {
    await ref.read(saveRequestsProvider)?.remove(id);
    _drop(id);
  }

  /// Saves [id], or only the clips of it in [only] when given. A summary
  /// that would stand in for the clip's own is saved only with [replace].
  Future<SaveOutcome> accept(
    String id, {
    Set<String>? only,
    bool replace = false,
  }) async {
    final files = ref.read(saveRequestsProvider);
    final p = state.where((s) => s.id == id).firstOrNull;
    if (files == null || p == null || !_allowed) return const SaveGone();
    if (p.isTranslation) {
      final outcome = await saveTranslation(ref, p);
      await files.remove(id);
      _drop(id);
      if (outcome is SaveDone) _logAccepted(p, 1);
      return outcome;
    }
    if (p.isSummary) {
      final outcome = await saveSummary(ref, p, replace: replace);
      switch (outcome) {
        case SaveBusy():
          return outcome;
        case SaveChanged():
          await _show();
          return outcome;
        default:
          await files.remove(id);
          _drop(id);
          if (outcome is SaveDone) _logAccepted(p, 1);
          return outcome;
      }
    }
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
    _logAccepted(p, adds.length);
    return done;
  }

  void _logAccepted(PendingSave p, int clips) => unawaited(
    ref
        .read(loggerProvider)
        .log(
          'save request accepted: ${p.request.kind.name}, $clips clips',
          tag: 'link',
        ),
  );

  /// Accepts every request that replaces nothing, each whole; a summary
  /// that would stand in for another is looked at on its own.
  Future<List<SaveOutcome>> acceptAll() async => [
    for (final p in [...state])
      if (!p.replaces && !p.busy) await accept(p.id),
  ];

  void _drop(String id) {
    _read = [..._read.where((r) => r.id != id)];
    state = [...state.where((s) => s.id != id)];
  }
}
