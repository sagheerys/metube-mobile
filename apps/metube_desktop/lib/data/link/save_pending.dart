import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart' show Transcript;

/// What a summary request would save, checked as the app checks a card a
/// model wrote, and the card it would stand in for.
class SummaryCheck {
  const SummaryCheck({required this.card, this.textPrint, this.existing});

  final ClipCard card;

  /// A print of the clip's text as it is now, so a later change of the
  /// text marks the summary as made from an older one.
  final String? textPrint;

  /// The clip's card in the same language, which accepting replaces. Never
  /// one the user edited: such a request is not shown at all.
  final Artifact? existing;
}

/// What a translation request would keep: the clip's text from the
/// assistant in that language, its lines on the times of the lines they
/// translate, and the one it would change.
class TranslationCheck {
  const TranslationCheck({
    required this.transcript,
    required this.lines,
    this.existing,
  });

  /// As it would be kept: the request's lines, and the lines of
  /// [existing] it does not cover.
  final Transcript transcript;

  /// The lines the request brings.
  final int lines;

  /// An earlier translation by an assistant in the same language, part or
  /// all of which accepting replaces.
  final Transcript? existing;
}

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
    this.summary,
    this.translation,
    this.busy = false,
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

  /// For a summary request, what it would save.
  final SummaryCheck? summary;

  /// For a translation request, what it would keep.
  final TranslationCheck? translation;

  /// For a summary request: the app is summarising the clip itself right
  /// now, and the request waits until that is done.
  final bool busy;

  String get id => request.id;
  bool get isTag => request.kind == SaveKind.tag;
  bool get isSummary => request.kind == SaveKind.summary;
  bool get isTranslation => request.kind == SaveKind.translation;

  /// Accepting it would replace something: looked at one by one, never by
  /// "accept all".
  bool get replaces =>
      summary?.existing != null || translation?.existing != null;

  /// What accepting it would add.
  List<LibraryItem> get adds => [
    for (final i in items)
      if (!already.contains(i.canonicalUrl)) i,
  ];
}

/// The requests the page shows. A clip that left the scope, or the
/// library, since the request was written is left out; a request with no
/// clip left is not shown at all, and the caller removes its file. So is a
/// summary request with no entry in [summaries]: one that did not pass the
/// checks, or would replace a summary the user edited; and a translation
/// request with none in [translations]. [busy] holds the clips being
/// summarised in the app.
List<PendingSave> resolveSaves(
  List<SaveRequest> requests, {
  required List<LibraryItem> items,
  required List<SavedPlaylist> playlists,
  required Set<String> inScope,
  Map<String, SummaryCheck> summaries = const {},
  Map<String, TranslationCheck> translations = const {},
  Set<String> busy = const {},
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
    if (r.kind == SaveKind.summary) {
      final check = summaries[r.id];
      if (check == null) continue;
      shown.add(
        PendingSave(
          request: r,
          items: clips,
          summary: check,
          busy: busy.contains(clips.single.canonicalUrl),
        ),
      );
      continue;
    }
    if (r.kind == SaveKind.translation) {
      final check = translations[r.id];
      if (check != null) {
        shown.add(PendingSave(request: r, items: clips, translation: check));
      }
      continue;
    }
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
  const SaveDone({required this.added, this.playlistId, this.replaced});

  final int added;

  /// The playlist made or added to, so the notice can open it.
  final String? playlistId;

  /// The card a saved summary replaced, kept as its previous version, so
  /// the notice can put it back.
  final ArtifactId? replaced;
}

/// The app is summarising the clip itself; the request still waits.
class SaveBusy extends SaveOutcome {
  const SaveBusy();
}

/// The clip gained a summary since the request was shown, so accepting it
/// would now replace one; it still waits, to be looked at again.
class SaveChanged extends SaveOutcome {
  const SaveChanged();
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
