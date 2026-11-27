import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';

import '../library_data.dart';
import 'link_settings.dart';
import 'link_snapshot.dart';

/// The library item behind [clip], when the clip is in the link scope as
/// it stands now; null otherwise. Requests come from a folder any program
/// on the computer can write to, so each worker asks this before doing
/// anything for one.
LibraryItem? linkItemOf(Ref ref, String clip) {
  final entries = ref.read(linkEntriesProvider).valueOrNull;
  final items = ref.read(libraryItemsProvider).valueOrNull;
  if (entries == null || items == null) return null;
  final shared = buildSnapshot(
    entries: entries,
    scope: ref.read(linkSettingsProvider).scope,
    now: DateTime.now().toUtc(),
  );
  if (shared.clip(clip) == null) return null;
  for (final e in entries) {
    if (clipIdFor(e.canonicalUrl) != clip) continue;
    return items.where((i) => i.canonicalUrl == e.canonicalUrl).firstOrNull;
  }
  return null;
}

/// Whether the link scope is known yet. At start-up the library and the
/// search index take seconds to load, and until then every clip would read
/// as outside the scope: a request written while Ember was closed (the
/// companion opens it for one) would be dropped unanswered. The workers
/// leave their inboxes alone until this is true; a request lasts minutes.
bool linkScopeReady(Ref ref) =>
    ref.read(linkEntriesProvider).valueOrNull != null &&
    ref.read(libraryItemsProvider).valueOrNull != null;
