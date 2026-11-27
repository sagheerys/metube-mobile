import 'library_snapshot.dart';
import 'library_tools.dart';
import 'look_files.dart';
import 'look_tools.dart';
import 'prepare_files.dart';
import 'prepare_status.dart';
import 'tool_answer.dart';

/// The two tools that let an assistant analyse a clip it cannot watch:
/// one asks Ember to prepare it (frames, on-screen text, speech), the
/// other returns its frames as pictures. Split from [LibraryTools] only to
/// keep each file short.
///
/// The companion stays without a network: it writes a request into the
/// inbox and reads what Ember wrote back. Ember is the gate that counts:
/// it checks the switch and the scope again before doing anything.
extension PrepareTools on LibraryTools {
  /// Asks Ember to prepare [id], or says where an earlier request stands.
  /// With [style], its style card is measured too, and a clip prepared
  /// before without one is asked for again.
  Future<ToolAnswer> prepareClip(String id, {bool style = false}) async {
    final snap = await library.snapshot();
    final clip = SnapshotClip.isClipId(id) ? snap.clip(id) : null;
    if (clip == null) return ToolAnswer.notInScope;
    if (!snap.prepare) return preparingOffAnswer;
    final files = PrepareFiles(library.dataDir);
    final now = clock();
    final known = await files.readStatus(id);
    final alive = await files.isAlive(now);
    if (known != null) {
      final under = switch (known.state) {
        PrepareState.ready => !known.isExpired(now),
        PrepareState.waiting || PrepareState.working => alive,
        PrepareState.failed => false,
      };
      // A style card asked for now, and not before, is new work.
      final styleNew = style && !known.styleAsked && known.style == null;
      if (under && !styleNew) return _where(clip, known);
    }
    await files.request(id, now, style: style);
    if (!alive) return _emberClosed;
    final until = now.add(waitForEmber);
    PrepareStatus? latest;
    while (clock().isBefore(until)) {
      await Future<void>.delayed(_poll);
      final s = await files.readStatus(id);
      // Only the answer to this request counts, not an earlier one.
      if (s == null || s.askedAt.isBefore(now)) continue;
      latest = s;
      if (s.state == PrepareState.ready || s.state == PrepareState.failed) {
        break;
      }
    }
    if (latest == null) {
      return ToolAnswer.data(ToolAnswer.sourceLibrary, {
        'clip': clip.id,
        'title': clip.title,
        'state': 'asked',
        'check_again_in_sec': 10,
        'next':
            'MeTube Ember has the request and starts shortly. Call '
            'metube_prepare_clip again to check.',
      });
    }
    return _where(clip, latest);
  }

  /// The frames of a prepared clip: up to three sheets of nine, each frame
  /// labelled with its time, or one frame near [atSec] at full size; or,
  /// with [fromSec] and [toSec], frames taken there on request ([look]).
  Future<ToolAnswer> frames(
    String id, {
    int page = 1,
    int? atSec,
    int? fromSec,
    int? toSec,
    String? region,
  }) async {
    if (region != null) {
      final part = LookRegion.fromWire(region);
      if (part == null) {
        return ToolAnswer.error(
          'region is one of: '
          '${[for (final r in LookRegion.values) r.wire].join(', ')}.',
        );
      }
      final stretch = fromSec != null || toSec != null;
      return zoom(id, atSec, part, stretch: stretch);
    }
    if (fromSec != null || toSec != null) return look(id, fromSec, toSec);
    final snap = await library.snapshot();
    final clip = SnapshotClip.isClipId(id) ? snap.clip(id) : null;
    if (clip == null) return ToolAnswer.notInScope;
    if (!snap.prepare) return preparingOffAnswer;
    final files = PrepareFiles(library.dataDir);
    final status = await files.readStatus(id);
    if (status == null ||
        (status.frames.isEmpty && status.state != PrepareState.ready)) {
      return const ToolAnswer.error(
        'This clip is not prepared. Call metube_prepare_clip first.',
      );
    }
    if (status.isExpired(clock())) {
      return const ToolAnswer.error(
        'This clip\'s frames were erased: they are kept for 24 hours. Call '
        'metube_prepare_clip to prepare it again.',
      );
    }
    if (status.frames.isEmpty) {
      return const ToolAnswer.error(
        'This clip has no picture: it is sound only. Read what was said '
        'with metube_get_transcript.',
      );
    }
    if (atSec != null) return _oneFrame(files, clip, status, atSec);
    final pages = (status.sheets.length / PrepareLimits.sheetsPerCall).ceil();
    if (page < 1 || page > pages) {
      return ToolAnswer.error('There are $pages pages of frames, from 1.');
    }
    final first = (page - 1) * PrepareLimits.sheetsPerCall;
    final shown = <Map<String, Object>>[];
    final pictures = <List<int>>[];
    for (var i = first; i < status.sheets.length; i++) {
      if (shown.length == PrepareLimits.sheetsPerCall) break;
      final bytes = await PrepareFiles.readPicture(files.sheetOf(id, i));
      if (bytes == null) return _framesGone;
      pictures.add(bytes);
      shown.add({
        'sheet': i + 1,
        'frames_at_sec': [for (final ms in status.sheets[i]) ms ~/ 1000],
      });
    }
    return ToolAnswer.data(
      ToolAnswer.sourceFrames,
      {
        'clip': clip.id,
        'title': clip.title,
        'page': page,
        'pages': pages,
        'frames_total': status.frames.length,
        'sheets': shown,
        'layout':
            'Each sheet holds up to nine frames, three to a row, read left '
            'to right and top to bottom, each labelled with its time.',
        if (page < pages) 'next_page': page + 1,
        'next':
            'For a clearer look at one frame, call again with at_sec. Read '
            'what was said and what was written with metube_get_transcript.',
      },
      results: shown.fold<int>(
        0,
        (n, s) => n + (s['frames_at_sec'] as List).length,
      ),
      pictures: pictures,
    );
  }

  Future<ToolAnswer> _oneFrame(
    PrepareFiles files,
    SnapshotClip clip,
    PrepareStatus status,
    int atSec,
  ) async {
    final wanted = atSec * 1000;
    var best = status.frames.first;
    for (final ms in status.frames) {
      if ((ms - wanted).abs() < (best - wanted).abs()) best = ms;
    }
    final bytes = await PrepareFiles.readPicture(files.frameOf(clip.id, best));
    if (bytes == null) return _framesGone;
    return ToolAnswer.data(
      ToolAnswer.sourceFrames,
      {'clip': clip.id, 'title': clip.title, 'frame_at_sec': best ~/ 1000},
      results: 1,
      pictures: [bytes],
    );
  }

  ToolAnswer _where(SnapshotClip clip, PrepareStatus s) => switch (s.state) {
    PrepareState.ready => ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'clip': clip.id,
      'title': clip.title,
      'state': 'ready',
      'frames': s.frames.length,
      'frame_pages': (s.sheets.length / PrepareLimits.sheetsPerCall).ceil(),
      'frames_erased_at': ?s.expiresAt?.toIso8601String(),
      'spoken': _partNote(s.speech, spoken: true),
      'screen': _partNote(s.screen, spoken: false),
      if (s.styleAsked) 'style_card': _styleNote(s.style),
      'next':
          'Call metube_get_frames to see the frames, page by page, and '
          'metube_get_transcript with text "spoken" and "screen" to read '
          'what was said and what was written.'
          '${s.style == PreparePart.done ? ' Call metube_get_style_card for how it is cut, spoken and coloured.' : ''}',
    }),
    PrepareState.failed => ToolAnswer.error(_failure(s.failure)),
    _ => ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'clip': clip.id,
      'title': clip.title,
      'state': 'preparing',
      'step': switch (s.step) {
        PrepareStep.screen => 'reading what is written on screen',
        PrepareStep.speech => 'transcribing the speech',
        PrepareStep.style => 'measuring its style',
        _ => 'taking frames',
      },
      'percent': s.percent,
      if (s.frames.isNotEmpty) 'frames_ready': s.frames.length,
      'check_again_in_sec': 15,
      'next':
          'MeTube Ember is preparing the clip on the user\'s computer. Tell '
          'the user, then call metube_prepare_clip again to check.'
          '${s.frames.isNotEmpty ? ' Its frames can be seen already.' : ''}',
    }),
  };

  static String _partNote(PreparePart? part, {required bool spoken}) =>
      switch (part) {
        PreparePart.done => spoken ? 'transcribed now' : 'read now',
        PreparePart.had =>
          spoken
              ? 'saved in MeTube Ember before this'
              : 'read by MeTube Ember before this',
        PreparePart.server =>
          'read now from the subtitles the MeTube server keeps beside the '
              'file',
        PreparePart.off =>
          spoken
              ? 'not transcribed: speech transcription is not set up in '
                    'MeTube Ember'
              : 'not read: reading on-screen text is off in MeTube Ember',
        PreparePart.none =>
          spoken ? 'no speech in the clip' : 'nothing is written on screen',
        PreparePart.failed =>
          spoken ? 'transcribing failed' : 'reading the screen failed',
        null => 'not tried',
      };

  static String _styleNote(PreparePart? part) => switch (part) {
    PreparePart.done => 'measured',
    PreparePart.none => 'none: the clip has no picture',
    PreparePart.failed => 'measuring failed',
    _ => 'not measured',
  };

  static String _failure(PrepareFailure? f) => switch (f) {
    PrepareFailure.noSource =>
      'The clip is neither on this computer nor reachable on the server, '
          'so MeTube Ember could not prepare it.',
    PrepareFailure.frames =>
      'MeTube Ember could not take the clip\'s frames. Call '
          'metube_prepare_clip again to retry.',
    PrepareFailure.stopped =>
      'The user stopped preparing this clip in MeTube Ember. Ask before '
          'trying again.',
    PrepareFailure.closed =>
      'MeTube Ember closed while it prepared this clip. Call '
          'metube_prepare_clip again to retry.',
    PrepareFailure.tooMany =>
      'MeTube Ember prepares at most ${PrepareLimits.perHour} clips an '
          'hour. Try again later.',
    null => 'MeTube Ember could not prepare this clip.',
  };

  static const _poll = Duration(milliseconds: 500);

  static const _emberClosed = ToolAnswer.error(
    'MeTube Ember is not open on this computer, and only it can prepare a '
    'clip. Ask the user to open MeTube Ember; the request waits ten '
    'minutes. Then call metube_prepare_clip again.',
  );

  static const _framesGone = ToolAnswer.error(
    'This clip\'s frames are no longer on the computer. Call '
    'metube_prepare_clip to prepare it again.',
  );
}

/// Said when the user has not allowed preparing clips, which taking frames
/// on request needs too.
const preparingOffAnswer = ToolAnswer.error(
  'Preparing clips is off. The user can allow it in MeTube Ember: '
  'Settings › AI › Link an assistant (MCP) › Allow preparing clips and '
  'seeing their frames.',
);
