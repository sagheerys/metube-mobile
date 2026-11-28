import 'library_snapshot.dart';
import 'library_tools.dart';
import 'prepare_files.dart';
import 'prepare_status.dart';
import 'prepare_tools.dart';
import 'style_card.dart';
import 'tool_answer.dart';

/// The tool that gives an assistant a clip's style card: what Ember
/// measured of how the clip is cut, spoken and coloured, with bursts of
/// frames around its clearest changes, for writing a video in its manner.
extension StyleTools on LibraryTools {
  /// Bursts from [fromBurst] on, as many as one answer carries; the rest
  /// are named for the next call.
  Future<ToolAnswer> styleCard(String id, {int fromBurst = 0}) async {
    final snap = await library.snapshot();
    final clip = SnapshotClip.isClipId(id) ? snap.clip(id) : null;
    if (clip == null) return ToolAnswer.notInScope;
    if (!snap.prepare) return preparingOffAnswer;
    final files = PrepareFiles(library.dataDir);
    final status = await files.readStatus(id);
    if (status == null || status.style == null) return _notStudied;
    if (status.isExpired(clock())) return _erased;
    if (status.style == PreparePart.none) {
      return const ToolAnswer.error(
        'This clip has no picture: it is sound only, so it has no style '
        'card. Read what was said with metube_get_transcript.',
      );
    }
    if (status.style != PreparePart.done) {
      return const ToolAnswer.error(
        'MeTube Ember could not measure this clip\'s style. Call '
        'metube_prepare_clip with study_style true to try again.',
      );
    }
    final card = await files.readStyle(id);
    if (card == null) return _erased;
    final count = card.bursts.length;
    if (fromBurst < 0 || (fromBurst > 0 && fromBurst >= count)) {
      return ToolAnswer.error(
        'This clip has $count bursts, numbered from 0. Leave from_burst out '
        'to start from the first.',
      );
    }
    final read = <List<int>>[];
    for (var i = fromBurst; i < count; i++) {
      final bytes = await PrepareFiles.readPicture(files.burstOf(id, i));
      if (bytes == null) return _erased;
      read.add(bytes);
    }
    final pictures = read.take(picturesFitting(read)).toList();
    final next = fromBurst + pictures.length;
    return ToolAnswer.data(
      ToolAnswer.sourceFrames,
      {
        'clip': clip.id,
        'title': clip.title,
        ...styleCardFacts(card),
        'layout':
            'Each picture is one burst: ${StyleLimits.framesPerBurst} frames '
            'from about one second, three to a row, read left to right and '
            'top to bottom, each labelled with its time. Burst 0 is the '
            'opening; the rest are the clearest changes of scene.',
        if (count > 0)
          'bursts_in_this_answer': [for (var i = fromBurst; i < next; i++) i],
        'next': next < count
            ? 'This answer holds bursts up to ${next - 1} of $count. Call '
                  'metube_get_style_card again with from_burst $next for '
                  'the rest.'
            : 'Read what was said with metube_get_transcript, and see the '
                  'frames between with metube_get_frames.',
      },
      results: count,
      pictures: pictures,
    );
  }

  static const _notStudied = ToolAnswer.error(
    'This clip\'s style was not measured. Call metube_prepare_clip with '
    'study_style true, then call this again when it is ready.',
  );

  static const _erased = ToolAnswer.error(
    'This clip\'s style card was erased with its frames: they are kept for '
    '24 hours. Call metube_prepare_clip with study_style true again.',
  );
}

/// The card as plain facts an assistant reads: seconds, not milliseconds,
/// and each number named for what it is.
Map<String, Object> styleCardFacts(StyleCard card) {
  double sec(int ms) => (ms / 100).round() / 10;
  final scenes = card.sceneLengths;
  return {
    'length_sec': sec(card.lengthMs),
    'scene_changes_at_sec': [for (final ms in card.changes) sec(ms)],
    'scenes': scenes.length,
    if (scenes.isNotEmpty) ...{
      'average_scene_sec': sec(scenes.reduce((a, b) => a + b) ~/ scenes.length),
      'shortest_scene_sec': sec(scenes.reduce((a, b) => a < b ? a : b)),
      'longest_scene_sec': sec(scenes.reduce((a, b) => a > b ? a : b)),
    },
    'scene_changes_note':
        'Changes of setting: a cut, a wipe or a fade to a new scene. A small '
        'jump closer within the same shot is not counted.',
    'bursts_at_sec': [for (final b in card.bursts) sec(b.first)],
    if (card.words case final w?) ...{
      'words_per_second': w.perSecond,
      'word_timing': w.perWord
          ? 'each word is timed in the transcript'
          : 'only each line is timed in the transcript',
    },
    if (card.screen case final s?) ...{
      'lines_written_on_screen': s.lines,
      'new_writing_per_minute': (s.lines * 600000 / card.lengthMs).round() / 10,
    },
    if (card.colours.isNotEmpty)
      'main_colours': [
        for (final c in card.colours) {'colour': c.hex, 'percent': c.percent},
      ],
    'silence_percent': ?card.silencePercent,
    'speech_percent': ?card.speechPercent,
    'sound_note':
        'Numbers about the sound, not the sound itself. Silence comes from '
        'loudness and speech from the transcript timing, so the two can add '
        'up to more than 100. Whether it has music and its beat are not '
        'measured.',
  };
}
