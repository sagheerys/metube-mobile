import 'library_snapshot.dart';
import 'library_tools.dart';
import 'look_files.dart';
import 'prepare_files.dart';
import 'prepare_tools.dart';
import 'tool_answer.dart';

/// A closer look at a stretch of a clip ([LookFiles]), the part of
/// `metube_get_frames` that takes frames on request rather than showing
/// the prepared ones. The clip need not be prepared: an assistant that
/// read the transcript can look at one moment of it.
extension LookTools on LibraryTools {
  Future<ToolAnswer> look(String id, int? fromSec, int? toSec) async {
    final snap = await library.snapshot();
    final clip = SnapshotClip.isClipId(id) ? snap.clip(id) : null;
    if (clip == null) return ToolAnswer.notInScope;
    if (!snap.prepare) return preparingOffAnswer;
    if (fromSec == null || toSec == null) {
      return const ToolAnswer.error(
        'Give both from_sec and to_sec for a stretch, or neither.',
      );
    }
    final span = LookLimits.maxSpan.inSeconds;
    if (fromSec < 0 || toSec <= fromSec) {
      return const ToolAnswer.error('to_sec must come after from_sec.');
    }
    if (toSec - fromSec > span) {
      return ToolAnswer.error(
        'One look covers at most $span seconds. Ask for a shorter stretch.',
      );
    }
    final length = clip.duration?.inSeconds;
    if (length != null && fromSec >= length) {
      return ToolAnswer.error('The clip is $length seconds long.');
    }
    final fromMs = fromSec * 1000;
    final toMs = (length != null && toSec > length ? length : toSec) * 1000;
    final files = LookFiles(library.dataDir);
    var asked = clock();
    final known = await files.readStatus(clip.id);
    final same =
        known != null && known.covers(fromMs, toMs) && !known.isExpired(asked);
    if (same && known.state == LookState.ready) {
      return _sheet(files, clip, known);
    }
    if (!await PrepareFiles(library.dataDir).isAlive(asked)) return _closed;
    // The same stretch asked a moment ago is still being taken: wait for
    // it rather than start again.
    if (same && known.state == LookState.working) {
      asked = known.askedAt;
    } else {
      await files.request(clip.id, fromMs, toMs, asked);
    }
    final until = clock().add(waitForEmber);
    LookStatus? latest;
    while (clock().isBefore(until)) {
      await Future<void>.delayed(_poll);
      final s = await files.readStatus(clip.id);
      if (s == null || s.askedAt.isBefore(asked) || !s.covers(fromMs, toMs)) {
        continue;
      }
      latest = s;
      if (s.state != LookState.working) break;
    }
    return switch (latest) {
      LookStatus(state: LookState.ready) => _sheet(files, clip, latest),
      LookStatus(state: LookState.failed, :final failure) => ToolAnswer.error(
        _failure(failure),
      ),
      _ => ToolAnswer.data(ToolAnswer.sourceLibrary, {
        'clip': clip.id,
        'title': clip.title,
        'from_sec': fromMs ~/ 1000,
        'to_sec': toMs ~/ 1000,
        'state': 'taking frames',
        'check_again_in_sec': 5,
        'next':
            'MeTube Ember is taking these frames. Call metube_get_frames '
            'again with the same from_sec and to_sec.',
      }),
    };
  }

  Future<ToolAnswer> _sheet(
    LookFiles files,
    SnapshotClip clip,
    LookStatus s,
  ) async {
    final bytes = await PrepareFiles.readPicture(files.sheetOf(clip.id));
    if (bytes == null) {
      return const ToolAnswer.error(
        'These frames are gone. Call metube_get_frames again to take them.',
      );
    }
    return ToolAnswer.data(
      ToolAnswer.sourceFrames,
      {
        'clip': clip.id,
        'title': clip.title,
        'from_sec': s.fromMs ~/ 1000,
        'to_sec': s.toMs ~/ 1000,
        'frames_at_sec': [for (final ms in s.frames) ms ~/ 1000],
        'layout':
            'One sheet of up to nine frames, three to a row, read left to '
            'right and top to bottom, each labelled with its time.',
        'next':
            'Read what was said there with metube_get_transcript and '
            'from_sec.',
      },
      results: s.frames.length,
      pictures: [bytes],
    );
  }

  static const _poll = Duration(milliseconds: 500);

  static const _closed = ToolAnswer.error(
    'MeTube Ember is not open on this computer, and only it can take a '
    'clip\'s frames. Ask the user to open it, then call metube_get_frames '
    'again.',
  );

  static String _failure(LookFailure? f) => switch (f) {
    LookFailure.noSource =>
      'The clip is neither on this computer nor reachable on the server, so '
          'MeTube Ember could not take its frames.',
    LookFailure.frames =>
      'MeTube Ember could not take frames there. Check that the stretch is '
          'inside the clip.',
    LookFailure.noPicture =>
      'This clip has no picture: it is sound only. Read what was said with '
          'metube_get_transcript.',
    LookFailure.tooMany =>
      'MeTube Ember takes at most ${LookLimits.perHour} such looks an hour. '
          'Try again later.',
    null => 'MeTube Ember could not take these frames.',
  };
}
