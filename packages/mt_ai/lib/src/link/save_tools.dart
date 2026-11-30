import 'library_snapshot.dart';
import 'library_tools.dart';
import 'save_requests.dart';
import 'summary_draft.dart';
import 'tool_answer.dart';
import 'translation_draft.dart';

/// The tools that let an assistant ask to save into the library: add a tag
/// to clips, make a playlist of them, or save a summary or a translation
/// it wrote. None
/// saves anything: each writes a request that waits for the user to accept
/// it in Ember.
///
/// The companion stays without a network and never touches the library
/// itself. Ember is the gate that counts: it shows the request, applies
/// what the user accepts, and checks the switch and the scope again.
extension SaveTools on LibraryTools {
  Future<ToolAnswer> tagClips(String tag, Object? clips, {String? assistant}) =>
      _ask(SaveKind.tag, tag, clips, assistant);

  Future<ToolAnswer> makePlaylist(
    String name,
    Object? clips, {
    String? assistant,
  }) => _ask(SaveKind.playlist, name, clips, assistant);

  /// Asks to save [summary], with its [points] and [mentions], as the card
  /// of [clipId], in the language MeTube shows summaries in. A summary the
  /// user edited by hand is never replaced, so that is refused here
  /// already; Ember checks it again before it shows the request.
  Future<ToolAnswer> saveSummary(
    String clipId,
    Object? summary, {
    Object? points,
    Object? mentions,
    String? assistant,
  }) async {
    final snap = await library.snapshot();
    if (!snap.save) return _savingOff;
    final language = snap.summaryLanguage;
    final clip = snap.clip(clipId);
    if (clip == null) return ToolAnswer.notInScope;
    if (language == null) {
      return const ToolAnswer.error(
        'MeTube Ember has not said which language it shows summaries in. '
        'Ask the user to open MeTube Ember once, then try again.',
      );
    }
    final problem = SummaryDraft.problem(
      summary,
      points,
      mentions,
      language: language,
      duration: clip.duration,
    );
    if (problem != null) return ToolAnswer.error(problem);
    final draft = SummaryDraft.fromArgs(summary, points, mentions);
    if (draft == null) {
      return const ToolAnswer.error('The summary could not be read.');
    }
    final existing = await library.cardOf(clip);
    if (existing != null && existing.edited) {
      return const ToolAnswer.error(
        'The user edited the summary of this clip by hand, and MeTube never '
        'replaces it. Tell the user; they can delete it in MeTube Ember '
        'first if they want yours instead.',
      );
    }
    final requests = SaveRequests(library.dataDir);
    if (await requests.waiting() >= SaveLimits.maxWaiting) return _full;
    final now = clock();
    final request = SaveRequest(
      id: SaveRequest.newId(now),
      kind: SaveKind.summary,
      name: language,
      clips: [clip.id],
      askedAt: now,
      assistant: SaveRequest.assistantName(assistant),
      summary: draft,
    );
    await requests.write(request);
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'request': request.id,
      'state': 'waiting_for_user',
      'clip': clip.id,
      'replaces_summary': existing != null,
      'next': existing != null
          ? 'Nothing is saved yet. The clip has a summary already; the user '
                'chooses in MeTube Ember whether yours replaces it, so tell '
                'them it is waiting there, not that it is done.'
          : 'Nothing is saved yet. The request waits for the user to accept '
                'it in MeTube Ember, so tell them it is waiting there, not '
                'that it is done.',
    });
  }

  /// Asks to keep [lines], translated from the clip's transcript in
  /// [from], as the clip's text in [language]. A long clip comes in parts,
  /// as the transcript tool gives it: a part for a request still waiting
  /// joins it, and a part sent again replaces itself.
  Future<ToolAnswer> saveTranslation(
    String clipId,
    String language,
    String from,
    Object? lines, {
    String? assistant,
  }) async {
    final snap = await library.snapshot();
    if (!snap.save) return _savingOff;
    final clip = snap.clip(clipId);
    if (clip == null) return ToolAnswer.notInScope;
    final to = language.trim(), source = from.trim();
    if (!TranslationDraft.isLanguage(to) ||
        !TranslationDraft.isLanguage(source)) {
      return const ToolAnswer.error(
        'Give language and from as language codes, such as "ar" and "en".',
      );
    }
    if (to == source) {
      return const ToolAnswer.error(
        'A translation goes into another language than its transcript.',
      );
    }
    if (!clip.transcripts.any((t) => t.language == source)) {
      return ToolAnswer.error(
        'The clip has no transcript in "$source". Translate from a language '
        'metube_get_transcript gave, and name it in from.',
      );
    }
    final problem = TranslationDraft.problem(
      lines,
      language: to,
      duration: clip.duration,
    );
    if (problem != null) return ToolAnswer.error(problem);
    final part = TranslationDraft.fromArgs(source, lines);
    if (part == null) {
      return const ToolAnswer.error('The lines could not be read.');
    }
    final requests = SaveRequests(library.dataDir);
    final waiting = (await requests.list())
        .where(
          (r) =>
              r.kind == SaveKind.translation &&
              r.name == to &&
              r.clips.single == clip.id &&
              r.translation?.from == source,
        )
        .lastOrNull;
    if (waiting == null && await requests.waiting() >= SaveLimits.maxWaiting) {
      return _full;
    }
    final whole = waiting == null ? part : waiting.translation!.merge(part);
    if (whole == null) {
      return const ToolAnswer.error(
        'A translation holds at most ${TranslationDraft.maxLines} lines.',
      );
    }
    final now = clock();
    final request = SaveRequest(
      id: waiting?.id ?? SaveRequest.newId(now),
      kind: SaveKind.translation,
      name: to,
      clips: [clip.id],
      askedAt: waiting?.askedAt ?? now,
      assistant: SaveRequest.assistantName(assistant),
      translation: whole,
    );
    await requests.write(request);
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'request': request.id,
      'state': 'waiting_for_user',
      'clip': clip.id,
      'language': to,
      'lines_received': part.lines.length,
      'lines_waiting': whole.lines.length,
      'next':
          'Nothing is saved yet. If the transcript goes on (it gave '
          'continue_from_sec), translate the rest and send it the same way: '
          'the parts of one clip and language join one request. Then tell '
          'the user it waits in MeTube Ember, not that it is done.',
    }, results: part.lines.length);
  }

  Future<ToolAnswer> _ask(
    SaveKind kind,
    String rawName,
    Object? rawClips,
    String? assistant,
  ) async {
    final snap = await library.snapshot();
    if (!snap.save) return _savingOff;
    final name = SaveRequest.cleanName(kind, rawName);
    if (name == null) {
      return ToolAnswer.error(
        kind == SaveKind.tag
            ? 'A tag is 1 to ${SaveLimits.maxTagLength} characters of '
                  'plain text.'
            : 'A playlist name is 1 to ${SaveLimits.maxPlaylistName} '
                  'characters of plain text.',
      );
    }
    final ids = <String>[
      ...{
        if (rawClips is List)
          for (final c in rawClips)
            if (c is String) c.trim(),
      },
    ];
    if (ids.isEmpty) {
      return const ToolAnswer.error(
        'Give the clips as a list of clip ids from an earlier answer.',
      );
    }
    if (ids.length > SaveLimits.maxClips) {
      return const ToolAnswer.error(
        'At most ${SaveLimits.maxClips} clips in one request. Split it.',
      );
    }
    for (final id in ids) {
      if (!SnapshotClip.isClipId(id) || snap.clip(id) == null) {
        return ToolAnswer.notInScope;
      }
    }
    final requests = SaveRequests(library.dataDir);
    if (await requests.waiting() >= SaveLimits.maxWaiting) return _full;
    final now = clock();
    final request = SaveRequest(
      id: SaveRequest.newId(now),
      kind: kind,
      name: name,
      clips: ids,
      askedAt: now,
      assistant: SaveRequest.assistantName(assistant),
    );
    await requests.write(request);
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'request': request.id,
      'state': 'waiting_for_user',
      kind == SaveKind.tag ? 'tag' : 'playlist': name,
      'clips': ids.length,
      'next':
          'Nothing is saved yet. The request waits for the user to accept '
          'it in MeTube Ember, so tell them it is waiting there, not that '
          'it is done.',
    }, results: ids.length);
  }

  static const _full = ToolAnswer.error(
    '${SaveLimits.maxWaiting} requests already wait for the user in '
    'MeTube Ember. Ask the user to look at them before asking again.',
  );

  static const _savingOff = ToolAnswer.error(
    'Saving is off. The user can allow it in MeTube Ember: Settings › AI › '
    'Link an assistant (MCP) › Allow saving.',
  );
}
