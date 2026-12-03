import 'library_snapshot.dart';
import 'library_tools.dart';
import 'point_files.dart';
import 'save_requests.dart' show SaveRequest;
import 'tool_answer.dart';

/// The two tools that join the assistant's view to the user's: one reads
/// the clips the user has chosen in Ember, the other asks Ember to show
/// the user the clips the assistant names. Neither changes anything in
/// the library.
///
/// The companion stays without a network: it reads what Ember wrote and
/// writes one request file. Ember is the gate that counts: it checks the
/// switch, the scope and privacy again before marking anything.
extension PointTools on LibraryTools {
  /// The clips the user has chosen in Ember's library, or the one playing
  /// when none is chosen; only those still in the link scope.
  Future<ToolAnswer> selectedClips({Object? cursor, int limit = 20}) async {
    final snap = await library.snapshot();
    if (snap.clips.isEmpty) return ToolAnswer.emptyScope;
    final from = offsetOf(cursor);
    if (from == null) return ToolAnswer.badCursor;
    final files = PointFiles(library.dataDir);
    // A choice left on disk by a window that closed without clearing it
    // is not the user's choice now.
    final open = await files.isAlive(clock());
    final chosen = open ? await files.readSelected() : null;
    final clips = <SnapshotClip>[
      for (final id in chosen?.clips ?? const <String>[]) ?snap.clip(id),
    ];
    if (clips.isEmpty) {
      return ToolAnswer.data(ToolAnswer.sourceLibrary, {
        'total': 0,
        'clips': const <Object>[],
        'next': open
            ? 'The user has not chosen any shared clip in MeTube Ember, and '
                  'none is playing. Ask them to select the clips in the '
                  'library (Ctrl+click), or name them so you can find them '
                  'with metube_find_clips.'
            : 'MeTube Ember is not open, so nothing is chosen. Ask the user '
                  'to open MeTube Ember and select the clips, or name them '
                  'so you can find them with metube_find_clips.',
      }, results: 0);
    }
    return pageOf(
      clips.map(clipBrief).toList(),
      from,
      limit,
      'clips',
      extra: {
        'chosen_by': chosen!.from == SelectedFrom.player
            ? 'playing: nothing is selected, so this is the clip open in '
                  'the player'
            : 'selected in the library',
        'chosen_at': chosen.writtenAt.toUtc().toIso8601String(),
        if (chosen.truncated)
          'note_more':
              'The user selected more clips than MeTube shares at once; '
              'these are the first ${PointLimits.maxSelected}.',
      },
    );
  }

  /// Asks Ember to bring its window forward and mark [clips] in the
  /// library, with a bar that names [assistant]. Ids outside the link
  /// scope are left out; Ember checks each again.
  Future<ToolAnswer> showClips(Object? clips, {String? assistant}) async {
    final snap = await library.snapshot();
    if (!snap.point) return _pointingOff;
    if (clips is! List ||
        clips.isEmpty ||
        clips.length > PointLimits.maxClips ||
        clips.any((c) => c is! String || !SnapshotClip.isClipId(c))) {
      return const ToolAnswer.error(
        'Give between 1 and ${PointLimits.maxClips} clip ids from earlier '
        'answers.',
      );
    }
    final ids = {for (final c in clips.cast<String>()) c};
    final shown = [
      for (final id in ids)
        if (snap.clip(id) != null) id,
    ];
    if (shown.isEmpty) return ToolAnswer.notInScope;
    final files = PointFiles(library.dataDir);
    final now = clock();
    if (!await files.isAlive(now)) return _emberClosed;
    await files.writeRequest(
      PointRequest(
        clips: shown,
        askedAt: now,
        assistant: SaveRequest.assistantName(assistant),
      ),
    );
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'state': 'shown',
      'clips': shown,
      if (ids.length > shown.length) 'not_found': ids.length - shown.length,
      'result':
          'MeTube Ember brings its window forward, opens the library and '
          'marks these clips there for the user. Nothing in the library '
          'changes. A new call replaces the marks.',
    }, results: shown.length);
  }
}

const _pointingOff = ToolAnswer.error(
  'The user has not allowed pointing at clips. They can turn it on in '
  'MeTube Ember: Settings › AI › Link an assistant (MCP) › Let the '
  'assistant point at clips. Name the clips in your answer instead.',
);

const _emberClosed = ToolAnswer.error(
  'MeTube Ember is not open. Ask the user to open MeTube Ember, then call '
  'this again; or name the clips in your answer instead.',
);
