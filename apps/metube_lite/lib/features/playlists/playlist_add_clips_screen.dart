import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart' show PlaylistItem, mtFormatDuration;
import 'package:mt_ui/mt_ui.dart';

import '../downloads_library/artwork_view.dart';
import '../downloads_library/library_providers.dart';
import '../downloads_library/local_item.dart';
import '../home/add_flow.dart' show platformKindOf;
import 'playlists_providers.dart';

/// Choosing clips from the library for one playlist, from inside it.
///
/// **Before this, clips reached a playlist only from the library**, one
/// item or one selection at a time, so filling a playlist meant leaving
/// it, finding each clip and coming back. Here the library opens inside
/// the playlist: search, a type, tick, add. What the playlist holds is
/// marked and cannot be ticked; the rest pops back as entries in the order
/// ticked, and the playlist's page adds them with an undo.
///
/// One readable column on a tablet too, as the playlist's own page is: a
/// list to tick down reads no better stretched across a wide screen.
class PlaylistAddClipsScreen extends ConsumerStatefulWidget {
  const PlaylistAddClipsScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<PlaylistAddClipsScreen> createState() =>
      _PlaylistAddClipsScreenState();
}

class _PlaylistAddClipsScreenState
    extends ConsumerState<PlaylistAddClipsScreen> {
  static const _types = [
    MediaTypeFilter.all,
    MediaTypeFilter.video,
    MediaTypeFilter.audio,
    MediaTypeFilter.shorts,
  ];

  String _query = '';
  MediaTypeFilter _type = MediaTypeFilter.all;

  /// Keyed by the library key, in the order ticked, which is the order
  /// they are added in; ticking one again sends it to the end.
  final _chosen = <String, LocalItem>{};

  void _toggle(LocalItem item) => setState(() {
    if (_chosen.remove(item.key) == null) _chosen[item.key] = item;
  });

  void _add() {
    if (_chosen.isEmpty) return;
    context.pop<List<PlaylistEntry>>([
      for (final item in _chosen.values) toPlaylistEntry(item),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.mtl;
    final playlist = (ref.watch(playlistsProvider).valueOrNull ?? const [])
        .where((p) => p.id == widget.playlistId)
        .firstOrNull;
    if (playlist == null) return Scaffold(appBar: AppBar());
    // The entries' own keys, and the library keys of the ones matched to a
    // file: an entry from the old Lite holds a path, not the item's key.
    final view = ref.watch(playlistViewProvider(widget.playlistId));
    final held = {
      for (final entry in playlist.items) entry.canonicalUrl,
      for (final item in view.valueOrNull?.items ?? const <PlaylistItem>[])
        item.canonicalUrl,
    };
    final labels = [
      l10n.filterAll,
      l10n.filterVideo,
      l10n.filterAudio,
      l10n.shortsFilter,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.playlistAddClipsTo(mtName(playlist.name))),
      ),
      body: MTReadableWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MTSpace.pagePad,
                MTSpace.xs,
                MTSpace.pagePad,
                MTSpace.sm,
              ),
              child: MTQuerySearchField(
                hint: l10n.searchVideos,
                query: _query,
                onChanged: (q) => setState(() => _query = q),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MTSpace.pagePad),
              child: MTChipRow(
                children: [
                  for (final (i, type) in _types.indexed)
                    MTFilterChoiceChip(
                      label: labels[i],
                      selected: _type == type,
                      onTap: () => setState(() => _type = type),
                    ),
                ],
              ),
            ),
            const SizedBox(height: MTSpace.sm),
            Expanded(child: _list(context, held)),
            // In the column, not the scaffold's bottom slot, so the
            // keyboard of a search lifts it with the list.
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  MTSpace.pagePad,
                  MTSpace.sm,
                  MTSpace.pagePad,
                  MTSpace.sm,
                ),
                child: FilledButton.icon(
                  onPressed: _chosen.isEmpty ? null : _add,
                  icon: const MTIcon(MTIcons.plus, size: 18),
                  label: Text(l10n.playlistAddCount(_chosen.length)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, Set<String> held) {
    final l10n = context.mtl;
    final library = ref.watch(localMediaProvider);
    final all = library.valueOrNull;
    if (all == null) {
      return library.hasError
          ? MTEmptyState(title: l10n.tryAgain, message: l10n.noVideosFound)
          : const Center(child: MTSpinner());
    }
    if (all.isEmpty) {
      return MTEmptyState(
        title: l10n.noVideosFound,
        message: l10n.playlistAddEmptyLibrary,
      );
    }
    final shown = buildLocalLibraryView(all, type: _type, query: _query);
    if (shown.isEmpty) {
      return MTEmptyState(
        title: l10n.noResults,
        message: l10n.noResultsMessage,
      );
    }
    final order = _chosen.keys.toList();
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: MTSpace.pagePad),
      itemCount: shown.length,
      itemBuilder: (context, index) {
        final item = shown[index];
        final there = held.contains(item.key);
        final place = order.indexOf(item.key);
        return _PickRow(
          key: ValueKey('pick-${item.key}'),
          item: item,
          already: there,
          order: there || place < 0 ? null : place + 1,
          onTap: there ? null : () => _toggle(item),
        );
      },
    );
  }
}

/// One library item to tick: the library's own card, its subtitle saying
/// when the playlist already holds it.
class _PickRow extends StatelessWidget {
  const _PickRow({
    super.key,
    required this.item,
    required this.already,
    required this.order,
    required this.onTap,
  });

  final LocalItem item;
  final bool already;
  final int? order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MTMediaCard(
    title: item.title,
    subtitle: already
        ? context.mtl.alreadyInPlaylist
        : mtMetaLine([
            mtTimeAgo(context, item.modified),
            mtFormatSize(item.sizeBytes),
          ]),
    thumbnail: artworkFor(
      item.thumbnail,
      decodeWidth: mtDecodeWidth(context, 98, 62),
    ),
    duration: item.duration == null ? null : mtFormatDuration(item.duration!),
    platform: platformKindOf(item.platform),
    favorite: item.favorite,
    audio: item.isAudio,
    selected: order != null,
    onTap: onTap,
    trailing: MTPickMark(order: order, already: already),
  );
}
