import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import 'playlists_providers.dart';

/// The picker's place in the route table: above the shell, so neither the
/// add-link button nor the mini player covers its add bar.
const playlistAddClipsRoute = '/playlist-add/:id';

String playlistAddClipsPath(String playlistId) =>
    '/playlist-add/${Uri.encodeComponent(playlistId)}';

/// Opens the library picker for one playlist and adds what comes back,
/// with an undo. The picker only chooses; the adding happens here, on the
/// playlist's own page, so the undo is offered where its result is seen.
Future<void> pickClipsInto(
  BuildContext context,
  WidgetRef ref,
  String playlistId,
) async {
  final entries = await context.push<List<PlaylistEntry>>(
    playlistAddClipsPath(playlistId),
  );
  if (entries == null || entries.isEmpty || !context.mounted) return;
  await addClipsWithUndo(context, ref, playlistId, entries);
}

/// Appends [entries] to the playlist in their order, and offers to take
/// back **exactly** what this call put in.
///
/// What the playlist already holds is left out before the write, by
/// either key an entry may carry: the store would skip it anyway, but the
/// undo would then remove a clip that was there before the add.
Future<void> addClipsWithUndo(
  BuildContext context,
  WidgetRef ref,
  String playlistId,
  List<PlaylistEntry> entries,
) async {
  final l10n = context.mtl;
  // The undo may come after this page has gone, so it reaches the
  // providers through the app's container rather than this widget's ref.
  final container = ProviderScope.containerOf(context, listen: false);
  final store = ref.read(playlistsStoreProvider);
  final before = (await store.byId(playlistId))?.items ?? const [];
  final held = {
    for (final entry in before) ...[entry.canonicalUrl, ?entry.legacyPath],
  };
  final added = <PlaylistEntry>[];
  for (final entry in entries) {
    if (held.add(entry.canonicalUrl)) added.add(entry);
  }
  if (!context.mounted) return;
  if (added.isEmpty) {
    showMTSnack(context, l10n.alreadyInPlaylist);
    return;
  }

  void refresh() => container
    ..invalidate(playlistsProvider)
    ..invalidate(playlistItemsProvider(playlistId));

  await store.addItems(playlistId, added);
  refresh();
  if (!context.mounted) return;
  showMTSnack(
    context,
    added.length == 1
        ? l10n.videoAdded
        : l10n.addedToPlaylistCount(added.length),
    type: MTSnackType.success,
    actionLabel: l10n.undo,
    onAction: () async {
      for (final entry in added) {
        await store.removeItem(playlistId, entry.canonicalUrl);
      }
      refresh();
    },
  );
}
