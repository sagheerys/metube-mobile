import 'library_snapshot.dart';
import 'library_tools.dart';
import 'save_requests.dart';
import 'tool_answer.dart';

/// The two tools that let an assistant ask to save into the library: add a
/// tag to clips, or make a playlist of them. Neither saves anything: each
/// writes a request that waits for the user to accept it in Ember.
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
    if (await requests.waiting() >= SaveLimits.maxWaiting) {
      return const ToolAnswer.error(
        '${SaveLimits.maxWaiting} requests already wait for the user in '
        'MeTube Ember. Ask the user to look at them before asking again.',
      );
    }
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

  static const _savingOff = ToolAnswer.error(
    'Saving is off. The user can allow it in MeTube Ember: Settings › AI › '
    'Link an assistant (MCP) › Allow saving.',
  );
}
