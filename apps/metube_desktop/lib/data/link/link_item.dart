import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';

import '../ai/privacy_data.dart';
import '../library_data.dart';
import 'link_servers.dart';
import 'link_settings.dart';
import 'link_snapshot.dart';

/// The library item behind [clip], when the clip is in the link scope as
/// it stands now; null otherwise. Requests come from a folder any program
/// on the computer can write to, so each worker asks this before doing
/// anything for one. A private clip is outside it, as it is in the
/// snapshot: a request naming one is not the companion's (it never sees
/// the clip) but some other program's, or one written in the moment
/// before the clip was made private.
LibraryItem? linkItemOf(Ref ref, String clip) => linkItemsOf(ref, [clip])[clip];

/// [linkItemOf] for several clips at once, checked against one view of
/// the scope: the clips in it, by id; any other is left out.
Map<String, LibraryItem> linkItemsOf(Ref ref, Iterable<String> clips) {
  final entries = ref.read(linkEntriesProvider).valueOrNull;
  final items = ref.read(libraryItemsProvider).valueOrNull;
  final private = ref.read(aiPrivateProvider).valueOrNull;
  if (entries == null || items == null || private == null) return const {};
  final shared = buildSnapshot(
    entries: entries,
    scope: ref.read(linkSettingsProvider).scope,
    privateFolders: private.folders,
    privateTags: private.tags,
    serverHosts: ref.read(linkServerHostsProvider),
    now: DateTime.now().toUtc(),
  );
  final wanted = {
    for (final c in clips)
      if (shared.clip(c) != null) c,
  };
  if (wanted.isEmpty) return const {};
  // The first item of a link wins, as a list search would find it.
  final byUrl = {for (final i in items.reversed) i.canonicalUrl: i};
  return {
    for (final e in entries)
      if (wanted.contains(clipIdFor(e.canonicalUrl)))
        clipIdFor(e.canonicalUrl): ?byUrl[e.canonicalUrl],
  };
}

/// Whether the link scope is known yet. At start-up the library and the
/// search index take seconds to load, and until then every clip would read
/// as outside the scope: a request written while Ember was closed (the
/// companion opens it for one) would be dropped unanswered. The workers
/// leave their inboxes alone until this is true; a request lasts minutes.
bool linkScopeReady(Ref ref) =>
    ref.read(linkEntriesProvider).valueOrNull != null &&
    ref.read(libraryItemsProvider).valueOrNull != null &&
    ref.read(aiPrivateProvider).hasValue;
