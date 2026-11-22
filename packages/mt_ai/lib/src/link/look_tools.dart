import 'library_snapshot.dart';
import 'library_tools.dart';
import 'look_files.dart';
import 'prepare_files.dart';
import 'prepare_tools.dart';
import 'tool_answer.dart';

/// A closer look at a clip ([LookFiles]), the part of `metube_get_frames`
/// that takes frames on request rather than showing the prepared ones: a
/// stretch of it on one sheet, or a part of one frame at the clip's own
/// resolution. The clip need not be prepared: an assistant that read the
/// transcript can look at one moment of it.
extension LookTools on LibraryTools {
  Future<ToolAnswer> look(String id, int? fromSec, int? toSec) async {
    final (clip, refused) = await _lookable(id);
    if (clip == null) return refused!;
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
    final toMs = (length != null && toSec > length ? length : toSec) * 1000;
    return _take(clip, fromSec * 1000, toMs, null);
  }

  /// [region] of the frame at [atSec], taken now at the clip's own
  /// resolution. [stretch] says from_sec or to_sec came with it.
  Future<ToolAnswer> zoom(
    String id,
    int? atSec,
    LookRegion region, {
    bool stretch = false,
  }) async {
    final (clip, refused) = await _lookable(id);
    if (clip == null) return refused!;
    if (stretch) {
      return const ToolAnswer.error(
        'region is a part of one frame: give it with at_sec, not with '
        'from_sec and to_sec.',
      );
    }
    if (atSec == null || atSec < 0) {
      return const ToolAnswer.error(
        'Give at_sec with region: the second whose frame to look at.',
      );
    }
    final length = clip.duration?.inSeconds;
    if (length != null && atSec >= length) {
      return ToolAnswer.error('The clip is $length seconds long.');
    }
    return _take(clip, atSec * 1000, atSec * 1000, region);
  }

  Future<(SnapshotClip?, ToolAnswer?)> _lookable(String id) async {
    final snap = await library.snapshot();
    final clip = SnapshotClip.isClipId(id) ? snap.clip(id) : null;
    if (clip == null) return (null, ToolAnswer.notInScope);
    if (!snap.prepare) return (null, preparingOffAnswer);
    return (clip, null);
  }

  /// Answers from a look already taken, or asks Ember for it and waits.
  Future<ToolAnswer> _take(
    SnapshotClip clip,
    int fromMs,
    int toMs,
    LookRegion? region,
  ) async {
    final files = LookFiles(library.dataDir);
    var asked = clock();
    final known = await files.readStatus(clip.id);
    final same =
        known != null &&
        known.covers(fromMs, toMs, region) &&
        !known.isExpired(asked);
    if (same && known.state == LookState.ready) {
      return _picture(files, clip, known);
    }
    if (!await PrepareFiles(library.dataDir).isAlive(asked)) return _closed;
    // The same look asked a moment ago is still being taken: wait for it
    // rather than start again.
    if (same && known.state == LookState.working) {
      asked = known.askedAt;
    } else {
      await files.request(clip.id, fromMs, toMs, asked, region: region);
    }
    final until = clock().add(waitForEmber);
    LookStatus? latest;
    while (clock().isBefore(until)) {
      await Future<void>.delayed(_poll);
      final s = await files.readStatus(clip.id);
      if (s == null ||
          s.askedAt.isBefore(asked) ||
          !s.covers(fromMs, toMs, region)) {
        continue;
      }
      latest = s;
      if (s.state != LookState.working) break;
    }
    return switch (latest) {
      LookStatus(state: LookState.ready) => _picture(files, clip, latest),
      LookStatus(state: LookState.failed, :final failure) => ToolAnswer.error(
        _failure(failure),
      ),
      _ => ToolAnswer.data(ToolAnswer.sourceLibrary, {
        'clip': clip.id,
        'title': clip.title,
        ..._where(fromMs, toMs, region),
        'state': 'taking frames',
        'check_again_in_sec': 5,
        'next':
            'MeTube Ember is taking ${region == null ? 'these frames' : 'this frame'}. '
            'Call metube_get_frames again with the same '
            '${region == null ? 'from_sec and to_sec' : 'at_sec and region'}.',
      }),
    };
  }

  Map<String, Object> _where(int fromMs, int toMs, LookRegion? region) =>
      region == null
      ? {'from_sec': fromMs ~/ 1000, 'to_sec': toMs ~/ 1000}
      : {'at_sec': fromMs ~/ 1000, 'region': region.wire};

  Future<ToolAnswer> _picture(
    LookFiles files,
    SnapshotClip clip,
    LookStatus s,
  ) async {
    final region = s.region;
    final file = region == null
        ? files.sheetOf(clip.id)
        : files.zoomOf(clip.id);
    final bytes = await PrepareFiles.readPicture(file);
    if (bytes == null) {
      return const ToolAnswer.error(
        'These frames are gone. Call metube_get_frames again to take them.',
      );
    }
    final size = (s.sourceWidth, s.sourceHeight);
    return ToolAnswer.data(
      ToolAnswer.sourceFrames,
      {
        'clip': clip.id,
        'title': clip.title,
        ..._where(s.fromMs, s.toMs, region),
        if (region == null)
          'frames_at_sec': [for (final ms in s.frames) ms ~/ 1000],
        if (region == null && s.frames.length > 1)
          'seconds_between_frames': _apart(s.frames),
        if (size case (final w?, final h?)) 'clip_resolution': '${w}x$h',
        'layout': region == null
            ? 'One sheet of up to nine frames, three to a row, read left to '
                  'right and top to bottom, each labelled with its time.'
            : region == LookRegion.whole
            ? 'The whole frame at this second, at up to '
                  '${LookLimits.zoomLargest} pixels on its long side.'
            : 'The ${region.wire.replaceAll('_', ' ')} part of the frame at '
                  'this second, at the clip\'s own resolution (shrunk only '
                  'past ${LookLimits.zoomLargest} pixels).',
        'next': region == null
            ? '${_closer(s.frames)}Read what was said there with '
                  'metube_get_transcript and from_sec. For small writing '
                  'on one frame, call again with at_sec and region.'
            : 'Another part of the same frame: the same at_sec with another '
                  'region.',
      },
      results: region == null ? s.frames.length : 1,
      pictures: [bytes],
    );
  }

  static const _poll = Duration(milliseconds: 500);

  /// The time between two frames of a look, to a tenth of a second.
  static num _apart(List<int> frames) {
    final tenths = ((frames[1] - frames[0]) / 100).round();
    return tenths % 10 == 0 ? tenths ~/ 10 : tenths / 10;
  }

  /// Frames further apart than the finest step can pass over a brief
  /// card or caption, so the assistant is told how to see it.
  static String _closer(List<int> frames) {
    if (frames.length < 2 ||
        frames[1] - frames[0] <= LookLimits.finest.inMilliseconds) {
      return '';
    }
    final span = LookLimits.finestSpan;
    return 'These frames are ${_apart(frames)} seconds apart, so something '
        'shown more briefly can fall between them: a stretch of $span '
        'seconds or less gives one frame each second. ';
  }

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
      'MeTube Ember could not take frames there. Check that the moment is '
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
