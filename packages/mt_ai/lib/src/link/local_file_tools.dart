import 'dart:io';

import 'copy_files.dart';
import 'library_snapshot.dart';
import 'library_tools.dart';
import 'tool_answer.dart';

/// The tool that tells an assistant with a terminal where a shared clip is
/// kept on this computer, so it works on that file instead of fetching the
/// clip from the internet. Only a path: the companion reads nothing of the
/// file, and an assistant without a terminal cannot open it.
///
/// A clip only on the user's server is copied here first, by Ember: it
/// holds the server's address and password, which the companion and the
/// assistant never see. The companion stays without a network: it writes
/// one request and reads what Ember wrote back. Ember is the gate that
/// counts: it checks the switch, the scope and privacy again.
extension LocalFileTools on LibraryTools {
  Future<ToolAnswer> localFile(String id) async {
    final snap = await library.snapshot();
    final clip = SnapshotClip.isClipId(id) ? snap.clip(id) : null;
    if (clip == null) return ToolAnswer.notInScope;
    if (await _kept(clip) case final answer?) return answer;
    if (!snap.prepare) return _copyingOff;
    final files = CopyFiles(library.dataDir);
    final now = clock();
    final alive = await files.isAlive(now);
    final known = await files.readStatus(clip.id);
    if (known != null) {
      final since = now.difference(known.changedAt);
      switch (known.state) {
        case CopyState.fetching when alive:
          return _fetching(clip, known, state: 'fetching');
        case CopyState.ready when since < CopyLimits.readyLag:
          // Finished, and on its way into the snapshot.
          return _fetching(clip, known, state: 'fetching');
        case CopyState.failed
            when since <
                (known.failure!.lasting
                    ? CopyLimits.lastingFailure
                    : CopyLimits.passingFailure):
          return ToolAnswer.error(_failure(known.failure!));
        default:
          break;
      }
    }
    // Written while Ember is closed, a request would wait for no one: it
    // starts a pull from the server, which only Ember open should do.
    if (!alive) return _emberClosed;
    await files.request(clip.id, now);
    final until = now.add(waitForEmber);
    CopyStatus? latest;
    while (clock().isBefore(until)) {
      await Future<void>.delayed(_poll);
      final s = await files.readStatus(clip.id);
      // Only the answer to this request counts, not an earlier one.
      if (s == null || s.askedAt.isBefore(now)) continue;
      latest = s;
      if (s.state == CopyState.failed) break;
      if (s.state == CopyState.ready) {
        final fresh = (await library.snapshot()).clip(clip.id);
        if (fresh == null) return ToolAnswer.notInScope;
        if (await _kept(fresh, state: 'fetched') case final answer?) {
          return answer;
        }
      }
    }
    if (latest?.state == CopyState.failed) {
      return ToolAnswer.error(_failure(latest!.failure!));
    }
    return _fetching(
      clip,
      latest,
      state: latest == null ? 'asked' : 'fetching',
    );
  }

  /// The path of [clip]'s copy on this computer, or null when it has none.
  Future<ToolAnswer?> _kept(SnapshotClip clip, {String state = 'ready'}) async {
    final path = clip.localFile;
    if (path == null) return null;
    final int size;
    try {
      // The type is checked, not only the name: a folder named like a
      // video is not one.
      if (await FileSystemEntity.type(path) != FileSystemEntityType.file) {
        return null;
      }
      size = await File(path).length();
    } on FileSystemException {
      return null;
    }
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'clip': clip.id,
      'title': clip.title,
      'state': state,
      'path': path,
      'size_bytes': size,
      'note':
          'The clip\'s own copy on the user\'s computer. Read it, or make '
          'new files from it elsewhere; never change, move or delete it. '
          'Only an assistant that can run commands on this computer can '
          'open it.',
    });
  }

  ToolAnswer _fetching(
    SnapshotClip clip,
    CopyStatus? s, {
    required String state,
  }) => ToolAnswer.data(ToolAnswer.sourceLibrary, {
    'clip': clip.id,
    'title': clip.title,
    'state': state,
    if (s != null && s.state == CopyState.fetching) 'percent': s.percent,
    'check_again_in_sec': 15,
    'next':
        'MeTube Ember is copying this clip from the user\'s server onto '
        'this computer, as an offline copy the user sees in its downloads. '
        'A long video can take a few minutes. Tell the user, then call '
        'metube_get_local_file again for its path. Never fetch the clip '
        'from the internet meanwhile.',
  });

  static String _failure(CopyFailure f) => switch (f) {
    CopyFailure.notOnServer =>
      'This clip has no file on the user\'s server to copy, so there is no '
          'copy on this computer. Work from its transcript and frames '
          'instead.',
    CopyFailure.tooLarge =>
      'This clip is larger than the '
          '${CopyLimits.maxBytes ~/ (1024 * 1024 * 1024)} GB MeTube Ember '
          'copies for an assistant. The user can make it available offline '
          'in MeTube Ember themselves; then call metube_get_local_file '
          'again.',
    CopyFailure.noSpace =>
      'The user\'s drive has no room for this clip. Tell the user; work '
          'from its transcript and frames instead.',
    CopyFailure.noFolder =>
      'MeTube Ember has no folder for offline copies. The user can choose '
          'one in its settings, under downloads; then call '
          'metube_get_local_file again.',
    CopyFailure.failed =>
      'MeTube Ember could not copy this clip from the user\'s server. Call '
          'metube_get_local_file again in a few minutes to try once more.',
    CopyFailure.cancelled =>
      'The user cancelled copying this clip in MeTube Ember. Ask before '
          'trying again.',
    CopyFailure.stopped =>
      'The user turned off what lets MeTube Ember copy clips for you. Ask '
          'before trying again.',
    CopyFailure.tooMany =>
      'MeTube Ember copies at most ${CopyLimits.perHour} clips an hour for '
          'an assistant. Try again later.',
  };

  static const _poll = Duration(milliseconds: 500);

  static const _copyingOff = ToolAnswer.error(
    'This clip has no copy on this computer: it plays from the user\'s '
    'server. MeTube Ember can copy it here if the user allows it: Settings '
    '› AI › Link an assistant (MCP) › Allow preparing clips and seeing '
    'their frames; or they can make the clip available offline in MeTube '
    'Ember. Never fetch it from the internet instead; work from its '
    'transcript and frames meanwhile.',
  );

  static const _emberClosed = ToolAnswer.error(
    'This clip has no copy on this computer yet, and only MeTube Ember can '
    'copy it from the user\'s server. Ask the user to open MeTube Ember, '
    'then call metube_get_local_file again.',
  );
}
