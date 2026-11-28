import 'library_snapshot.dart';
import 'library_tools.dart';
import 'prepare_files.dart';
import 'prepare_status.dart';
import 'prepare_tools.dart';
import 'style_card.dart';
import 'style_references.dart';
import 'style_shared.dart';
import 'tool_answer.dart';

/// The tool that studies several clips' style together: it asks Ember to
/// prepare and measure each clip not yet studied, without waiting on any
/// one of them, and answers with what is ready so far. Numbers only, no
/// pictures: five clips' bursts would pass what an assistant takes in one
/// answer, so each clip's are read with its own style card.
extension ReferencesTools on LibraryTools {
  Future<ToolAnswer> studyStyles({String? tag, Object? clips}) async {
    final snap = await library.snapshot();
    if (snap.clips.isEmpty) return ToolAnswer.emptyScope;
    if (!snap.prepare) return preparingOffAnswer;
    if ((tag == null) == (clips == null)) {
      return const ToolAnswer.error(
        'Give either a tag or a list of clips, not both and not neither.',
      );
    }
    final picked = <SnapshotClip>[];
    int? matched;
    if (tag != null) {
      if (!StyleReferences.isTag(tag)) {
        return const ToolAnswer.error('That is not a tag: one short line.');
      }
      final wanted = tag.trim().toLowerCase();
      final all = [
        for (final c in snap.clips)
          if (c.tags.any((t) => t.toLowerCase() == wanted)) c,
      ];
      matched = all.length;
      picked.addAll(all.take(ReferenceLimits.most));
    } else {
      if (clips is! List || clips.length > ReferenceLimits.most) {
        return const ToolAnswer.error('clips is a list of two to five ids.');
      }
      for (final id in clips) {
        final clip = id is String && SnapshotClip.isClipId(id)
            ? snap.clip(id)
            : null;
        // One clip outside the user's choice refuses the whole request,
        // as the saving tools do: nothing is half done.
        if (clip == null) return ToolAnswer.notInScope;
        if (!picked.contains(clip)) picked.add(clip);
      }
    }
    if (picked.length < ReferenceLimits.least) {
      return ToolAnswer.error(
        tag != null
            ? 'Only ${picked.length} shared clip has the tag "$tag"; a shared '
                  'style needs at least two.'
            : 'A shared style needs at least two different clips.',
      );
    }
    final files = PrepareFiles(library.dataDir);
    final now = clock();
    if (!await files.isAlive(now)) return _emberClosed;
    final request = StyleReferences(
      tag: tag?.trim(),
      clips: [for (final c in picked) c.id],
      askedAt: now,
    );
    await files.writeReferences(request);
    final rows = <Map<String, Object?>>[];
    final ready = <StyleNumbers>[];
    for (final clip in picked) {
      final (state, numbers) = await _studied(files, clip.id, now);
      if (numbers != null) ready.add(numbers);
      rows.add({
        'number': rows.length + 1,
        'clip': clip.id,
        'title': clip.title,
        'state': state,
        if (numbers != null) ...numbersFacts(numbers),
      });
    }
    final all = ready.length == picked.length;
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'references': request.id,
      'tag': ?request.tag,
      'clips_with_tag': ?matched,
      'studied': ready.length,
      'of': picked.length,
      'clips': rows,
      if (ready.length >= ReferenceLimits.least)
        'shared': sharedFacts(SharedStyle.of(ready)),
      'shared_note':
          'Worked out by MeTube Ember: the range of each number and what '
          'most of the clips agree on. It does not judge quality.',
      'next': all
          ? 'See each clip\'s motion with metube_get_style_card, read what '
                'was said with metube_get_transcript, then describe the '
                'style they share.'
          : 'Some clips are still being prepared. Call metube_study_styles '
                'again with the same ${tag != null ? 'tag' : 'clips'} in '
                'about 30 seconds; the shared card fills in as they finish.',
    }, results: picked.length);
  }

  /// Where [id] stands, and its numbers once studied. A clip with no card
  /// and none under way is asked for, with its style.
  Future<(String, StyleNumbers?)> _studied(
    PrepareFiles files,
    String id,
    DateTime now,
  ) async {
    final s = await files.readStatus(id);
    final kept =
        s != null && s.state == PrepareState.ready && !s.isExpired(now);
    if (kept && s.style == PreparePart.done) {
      final card = await files.readStyle(id);
      if (card != null) return ('studied', StyleNumbers.of(card));
    }
    if (kept && s.style == PreparePart.none) return ('sound_only', null);
    final busy =
        s != null &&
        s.styleAsked &&
        (s.state == PrepareState.waiting || s.state == PrepareState.working);
    if (busy) return ('preparing', null);
    await files.request(id, now, style: true);
    return ('asked', null);
  }

  static const _emberClosed = ToolAnswer.error(
    'MeTube Ember is not open on the user\'s computer, so it cannot '
    'prepare clips now. Ask the user to open it, then call this again.',
  );
}

double _sec(int ms) => (ms / 100).round() / 10;

/// One clip's numbers as an assistant reads them, in seconds.
Map<String, Object> numbersFacts(StyleNumbers n) => {
  'length_sec': _sec(n.lengthMs),
  'scenes': n.scenes,
  'average_scene_sec': _sec(n.averageSceneMs),
  'first_scene_change_sec': ?(n.firstChangeMs == null
      ? null
      : _sec(n.firstChangeMs!)),
  'words_per_second': ?n.wordsPerSecond,
  if (n.perWord case final w?)
    'word_timing': w ? 'each word' : 'each line only',
  'new_writing_per_minute': ?n.screenPerMinute,
  'speech_percent': ?n.speechPercent,
  'silence_percent': ?n.silencePercent,
  if (n.colours.isNotEmpty) 'main_colours': [for (final c in n.colours) c.hex],
};

/// The shared card as an assistant reads it.
Map<String, Object> sharedFacts(SharedStyle s) {
  List<double> sec(StyleRange<int> r) => [_sec(r.least), _sec(r.most)];
  List<num> plain<T extends num>(StyleRange<T> r) => [r.least, r.most];
  return {
    'average_scene_sec_range': sec(s.averageSceneMs),
    'first_scene_change_sec_range': ?(s.firstChangeMs == null
        ? null
        : sec(s.firstChangeMs!)),
    if (s.noChange > 0) 'clips_with_no_scene_change': s.noChange,
    'words_per_second_range': ?(s.wordsPerSecond == null
        ? null
        : plain(s.wordsPerSecond!)),
    if (s.timed > 0)
      'clips_timing_each_word': '${s.perWord} of ${s.timed} with a transcript',
    'new_writing_per_minute_range': ?(s.screenPerMinute == null
        ? null
        : plain(s.screenPerMinute!)),
    'speech_percent_range': ?(s.speechPercent == null
        ? null
        : plain(s.speechPercent!)),
    if (s.colours.isNotEmpty)
      'colours_most_share': [
        for (final c in s.colours)
          {'colour': StyleColour(rgb: c.rgb, percent: 0).hex, 'clips': c.clips},
      ],
  };
}
