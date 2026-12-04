import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/library_data.dart';
import '../../data/lists_data.dart';
import '../../shell/ember_dialog.dart';
import '../../shell/pill.dart';
import '../../shell/shell_metrics.dart';
import '../library/artwork.dart';

/// Chooses clips from the library for one saved list: a search, the kind
/// of clip, and a tick per clip. What the list holds is marked and cannot
/// be ticked; the rest comes back in the order ticked, or null when the
/// dialog is closed without adding. The list's page adds them, so the
/// undo is offered where the result is seen.
Future<List<PlaylistItem>?> showAddClipsDialog(
  BuildContext context,
  String listId,
) => showEmberDialog<List<PlaylistItem>>(
  context: context,
  builder: (_) => AddClipsDialog(listId: listId),
);

class AddClipsDialog extends ConsumerStatefulWidget {
  const AddClipsDialog({super.key, required this.listId});

  final String listId;

  @override
  ConsumerState<AddClipsDialog> createState() => _AddClipsDialogState();
}

class _AddClipsDialogState extends ConsumerState<AddClipsDialog> {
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

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final list = (ref.watch(playlistsProvider).valueOrNull ?? const [])
        .where((p) => p.id == widget.listId)
        .firstOrNull;
    final held = {
      for (final entry in list?.items ?? const <PlaylistEntry>[])
        entry.canonicalUrl,
    };
    return AlertDialog(
      title: Text(
        l.playlistAddClipsTo(mtName(list?.name)),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      content: SizedBox(
        width: EmberShellSize.addDialog,
        // The dialog's column lets this give way in a short window.
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MTSearchField(
              hint: l.searchVideos,
              autofocus: true,
              onChanged: (q) => setState(() => _query = q),
            ),
            const SizedBox(height: MTSpace.sm),
            Wrap(
              spacing: MTSpace.xs,
              runSpacing: MTSpace.xs,
              children: [
                for (final (type, label) in [
                  (MediaTypeFilter.all, l.filterAll),
                  (MediaTypeFilter.video, l.filterVideo),
                  (MediaTypeFilter.audio, l.filterAudio),
                  (MediaTypeFilter.shorts, l.shortsFilter),
                ])
                  EmberPill(
                    label: label,
                    selected: _type == type,
                    onTap: () => setState(() => _type = type),
                  ),
              ],
            ),
            const SizedBox(height: MTSpace.sm),
            Expanded(child: _list(context, held)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton.icon(
          onPressed: _chosen.isEmpty
              ? null
              : () => Navigator.of(context).pop([
                  for (final item in _chosen.values) toPlaylistItem(item),
                ]),
          icon: const MTIcon(MTIcons.plus, size: MTSpace.lg),
          label: Text(l.playlistAddCount(_chosen.length)),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, Set<String> held) {
    final l = context.mtl;
    final asked = ref.watch(libraryItemsProvider);
    final all = asked.valueOrNull;
    Widget note(String title, String message) => Center(
      child: SingleChildScrollView(
        child: MTEmptyFrame(title: title, message: message),
      ),
    );
    if (all == null) {
      return asked.hasError
          ? note(l.tryAgain, l.noVideosFound)
          : const Center(child: MTSpinner());
    }
    if (all.isEmpty) return note(l.noVideosFound, l.playlistAddEmptyLibrary);
    final shown = buildLibraryView(all, type: _type, query: _query);
    if (shown.isEmpty) return note(l.noResults, l.noResultsMessage);
    final order = _chosen.keys.toList();
    return ListView.builder(
      itemCount: shown.length,
      itemBuilder: (context, i) {
        final item = shown[i];
        final there = held.contains(item.canonicalUrl);
        final place = order.indexOf(item.canonicalUrl);
        final chosen = !there && place >= 0;
        return MTMediaCard(
          key: ValueKey('pick-${item.canonicalUrl}'),
          title: item.title,
          subtitle: there
              ? l.alreadyInPlaylist
              : mtMetaLine([
                  item.uploader,
                  if (item.timestamp != null)
                    mtTimeAgo(context, item.timestamp!),
                ]),
          thumbnail: artworkFor(
            ref,
            context,
            item.thumbnail,
            width: _thumbWidth,
            height: _thumbHeight,
          ),
          duration: item.duration == null
              ? null
              : mtFormatDuration(item.duration!),
          favorite: item.favorite,
          audio: item.isAudio,
          selected: chosen,
          onTap: there ? null : () => _toggle(item),
          trailing: MTPickMark(
            order: chosen ? place + 1 : null,
            already: there,
          ),
        );
      },
    );
  }

  /// The cover box of a full `MTMediaCard`, for decoding at the size drawn.
  static const double _thumbWidth = 98;
  static const double _thumbHeight = 62;
}
