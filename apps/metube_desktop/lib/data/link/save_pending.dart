import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

/// A save request as the link page shows it: the clips it names that are
/// still in the link scope, in the assistant's order, and what accepting
/// it would change.
class PendingSave {
  const PendingSave({
    required this.request,
    required this.items,
    this.already = const {},
    this.playlist,
    this.tagExists = false,
  });

  final SaveRequest request;
  final List<LibraryItem> items;

  /// The clips that already carry the tag, or are already in the playlist:
  /// shown faded, and never added twice.
  final Set<String> already;

  /// The playlist of the request's name, when one exists: the clips go to
  /// its end instead of a new list.
  final SavedPlaylist? playlist;

  /// Whether some clip already carries the tag, so it is not a new one.
  final bool tagExists;

  String get id => request.id;
  bool get isTag => request.kind == SaveKind.tag;

  /// What accepting it would add.
  List<LibraryItem> get adds => [
    for (final i in items)
      if (!already.contains(i.canonicalUrl)) i,
  ];
}

/// The requests the page shows. A clip that left the scope, or the
/// library, since the request was written is left out; a request with no
/// clip left is not shown at all, and the caller removes its file.
List<PendingSave> resolveSaves(
  List<SaveRequest> requests, {
  required List<LibraryItem> items,
  required List<SavedPlaylist> playlists,
  required Set<String> inScope,
}) {
  final byId = {
    for (final i in items)
      if (inScope.contains(clipIdFor(i.canonicalUrl)))
        clipIdFor(i.canonicalUrl): i,
  };
  final shown = <PendingSave>[];
  for (final r in requests) {
    final clips = [for (final id in r.clips) ?byId[id]];
    if (clips.isEmpty) continue;
    if (r.kind == SaveKind.tag) {
      shown.add(
        PendingSave(
          request: r,
          items: clips,
          already: {
            for (final i in clips)
              if (i.tags.contains(r.name)) i.canonicalUrl,
          },
          tagExists: items.any((i) => i.tags.contains(r.name)),
        ),
      );
      continue;
    }
    final list = playlists.where((p) => p.name == r.name).firstOrNull;
    final inList = {...?list?.items.map((e) => e.canonicalUrl)};
    shown.add(
      PendingSave(
        request: r,
        items: clips,
        playlist: list,
        already: {
          for (final i in clips)
            if (inList.contains(i.canonicalUrl)) i.canonicalUrl,
        },
      ),
    );
  }
  return shown;
}

/// What accepting a request did, for the notice that confirms it.
sealed class SaveOutcome {
  const SaveOutcome();
}

class SaveDone extends SaveOutcome {
  const SaveDone({required this.added, this.playlistId});

  final int added;

  /// The playlist made or added to, so the notice can open it.
  final String? playlistId;
}

/// A new tag would pass [MTConstants.maxTags]; nothing was saved and the
/// request still waits.
class SaveTagLimit extends SaveOutcome {
  const SaveTagLimit();
}

/// The request was decided elsewhere or vanished before it could be.
class SaveGone extends SaveOutcome {
  const SaveGone();
}
