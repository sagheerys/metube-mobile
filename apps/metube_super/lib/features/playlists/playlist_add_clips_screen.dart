import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../library/artwork_view.dart';
import '../library/library_providers.dart';
import 'playlists_providers.dart';

/// Choosing clips from the unified library for one playlist, from inside
/// it.
///
/// **Before this, clips reached a playlist only from the library**, one
/// item or one selection at a time, so filling a playlist meant leaving
/// it, finding each clip and coming back. Here the library opens inside
/// the playlist: search, a type, tick, add. What the playlist holds is
/// marked and cannot be ticked; the rest pops back as entries in the order
/// ticked, and the playlist's page adds them with an undo. The server's
/// clips and the ones kept on this phone are offered alike, as the
/// library shows them.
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

  /// Keyed by canonicalUrl, in the order ticked, which is the order they
  /// are added in; ticking one again sends it to the end.
  final _chosen = <String, LibraryItem>{};

  void _toggle(LibraryItem item) => setState(() {
    if (_chosen.remove(item.canonicalUrl) == null) {
      _chosen[item.canonicalUrl] = item;
    }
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
    final held = {for (final entry in playlist.items) entry.canonicalUrl};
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
    final library = ref.watch(libraryItemsProvider);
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
    final shown = buildLibraryView(all, type: _type, query: _query);
    if (shown.isEmpty) {
      return MTEmptyState(
        title: l10n.noResults,
        message: l10n.noResultsMessage,
      );
    }
    final order = _chosen.keys.toList();
    final api = ref.read(apiClientProvider);
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: MTSpace.pagePad),
      itemCount: shown.length,
      itemBuilder: (context, index) {
        final item = shown[index];
        final there = held.contains(item.canonicalUrl);
        final place = order.indexOf(item.canonicalUrl);
        return _PickRow(
          key: ValueKey('pick-${item.canonicalUrl}'),
          item: item,
          api: api,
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
    required this.api,
    required this.already,
    required this.order,
    required this.onTap,
  });

  final LibraryItem item;
  final MeTubeApiClient? api;
  final bool already;
  final int? order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.mtl;
    return MTMediaCard(
      title: item.title,
      subtitle: already
          ? l10n.alreadyInPlaylist
          : mtMetaLine([
              item.uploader,
              if (item.timestamp != null) mtTimeAgo(context, item.timestamp!),
            ]),
      thumbnail: artworkFor(
        item.thumbnail,
        // The server's own covers want its credentials; the platforms'
        // never get them.
        headers: switch (item.thumbnail) {
          final url? => api?.imageHeadersFor(url),
          null => null,
        },
        decodeWidth: mtDecodeWidth(context, 98, 62),
      ),
      duration: item.duration == null ? null : mtFormatDuration(item.duration!),
      platform: platformKindOf(MediaPlatform.detect(item.canonicalUrl)),
      // Only a copy kept on this phone earns a mark, as in the library.
      location: item.location,
      locationLabel: switch (item.location) {
        MTMediaLocation.offline ||
        MTMediaLocation.both => l10n.availabilityOffline,
        MTMediaLocation.onServer || MTMediaLocation.none => null,
      },
      favorite: item.favorite,
      audio: item.isAudio,
      selected: order != null,
      onTap: onTap,
      trailing: MTPickMark(order: order, already: already),
    );
  }
}
