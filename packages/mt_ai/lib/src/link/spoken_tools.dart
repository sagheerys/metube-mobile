import 'dart:convert';

import 'package:mt_transcripts/offline.dart';

import 'library_snapshot.dart';
import 'library_tools.dart';
import 'tool_answer.dart';

/// A language as the tools accept it: `en`, `ar`, `pt-BR`. Checked before
/// use, since the value comes from the assistant and may be echoed back.
final languageCode = RegExp(r'^[A-Za-z]{2,3}(-[A-Za-z0-9]{2,8})?$');

/// The tools that read what was said in a clip. Split from [LibraryTools]
/// only to keep each file short; they share its library.
extension SpokenTools on LibraryTools {
  /// Moments where [query] was said, across every clip in scope: the
  /// closest matches first, a few moments per clip.
  Future<ToolAnswer> searchSpoken(
    String query, {
    Object? cursor,
    int limit = 10,
  }) async {
    final snap = await library.snapshot();
    if (snap.clips.isEmpty) return ToolAnswer.emptyScope;
    final from = offsetOf(cursor);
    if (from == null) return ToolAnswer.badCursor;
    if (SearchText.fold(query).trim().length < TranscriptIndex.minQueryLength) {
      return const ToolAnswer.error(
        'The phrase is too short to search for. Use at least two letters.',
      );
    }
    final index = await library.index();
    final results = <Map<String, Object?>>[];
    for (final found in index.search(query, perClip: 3)) {
      final id = library.idForTranscriptKey(found.canonicalUrl);
      final clip = id == null ? null : snap.clip(id);
      if (clip == null) continue;
      results.add({
        'clip': clip.id,
        'title': clip.title,
        'moments_found': found.total,
        'moments': [
          for (final h in found.hits)
            {
              'at_sec': h.start.inSeconds,
              'line': h.text,
              'next_line': ?h.next,
              'language': h.language,
              'match': h.kind.name,
              'url': ?pageAt(clip, h.start),
              'open_in_app': emberLink(clip, h.start),
            },
        ],
      });
    }
    return pageOf(
      results,
      from,
      limit.clamp(1, 20),
      'clips',
      source: ToolAnswer.sourceTranscript,
    );
  }

  /// The clip's chapters, found from the pauses in its speech: where each
  /// begins and how it opens.
  Future<ToolAnswer> chapters(String id, {String? language}) async {
    final picked = await _transcriptOf(id, language);
    if (picked.$2 case final error?) return error;
    final (clip, transcript) = (picked.$1!, picked.$3!);
    final found = chaptersOf(transcript.segments);
    return ToolAnswer.data(ToolAnswer.sourceTranscript, {
      'clip': clip.id,
      'title': clip.title,
      'language': transcript.language,
      'chapters': [
        for (final c in found)
          {
            'at_sec': c.start.inSeconds,
            'opening': c.opening,
            'open_in_app': emberLink(clip, c.start),
          },
      ],
      if (found.isEmpty)
        'chapters_note':
            'The clip is too short or too even to split into chapters.',
    });
  }

  /// What was said between [fromSec] and [toSec], line by line with the
  /// second of each, cut at [maxChars] with the second to continue from.
  Future<ToolAnswer> transcript(
    String id, {
    String? language,
    String text = 'spoken',
    int fromSec = 0,
    int? toSec,
    int maxChars = 6000,
  }) async {
    if (text == 'screen') {
      return _screenText(
        id,
        fromSec: fromSec,
        toSec: toSec,
        maxChars: maxChars,
      );
    }
    final picked = await _transcriptOf(id, language);
    if (picked.$2 case final error?) return error;
    final (clip, t) = (picked.$1!, picked.$3!);
    final budget = maxChars.clamp(500, ToolAnswer.maxChars - 2000);
    final start = Duration(seconds: fromSec < 0 ? 0 : fromSec);
    final end = toSec == null ? null : Duration(seconds: toSec);
    final lines = <Map<String, Object>>[];
    var used = 0;
    Duration? resumeAt;
    for (final s in t.segments) {
      if (s.end <= start) continue;
      if (end != null && s.start >= end) break;
      final text = s.text.trim();
      if (text.isEmpty) continue;
      final line = {'at_sec': s.start.inSeconds, 'text': text};
      // The line as it will be sent: on short lines the keys and quotes
      // weigh as much as the words.
      final size = jsonEncode(line).length + 1;
      if (used + size > budget && lines.isNotEmpty) {
        resumeAt = s.start;
        break;
      }
      used += size;
      lines.add(line);
    }
    return ToolAnswer.data(ToolAnswer.sourceTranscript, {
      'clip': clip.id,
      'title': clip.title,
      'language': t.language,
      // A language kept in two sources is one language to ask for.
      'languages_available': {for (final x in clip.transcripts) x.language}
          .toList(),
      'transcript_source': t.source,
      'lines': lines,
      if (resumeAt != null) 'continue_from_sec': resumeAt.inSeconds,
    });
  }

  /// What was written on the clip's screen between two seconds, each line
  /// from the second it first showed.
  Future<ToolAnswer> _screenText(
    String id, {
    required int fromSec,
    required int? toSec,
    required int maxChars,
  }) async {
    final clip = await library.clip(id);
    if (clip == null) return ToolAnswer.notInScope;
    final read = await library.screenTextOf(clip);
    if (read == null) {
      return const ToolAnswer.error(
        'MeTube has not read what is written on this clip\'s screen. When '
        'the user allows preparing clips, metube_prepare_clip reads it.',
      );
    }
    final budget = maxChars.clamp(500, ToolAnswer.maxChars - 2000);
    final start = Duration(seconds: fromSec < 0 ? 0 : fromSec);
    final end = toSec == null ? null : Duration(seconds: toSec);
    final lines = <Map<String, Object>>[];
    var used = 0;
    Duration? resumeAt;
    for (final l in read.lines) {
      if (l.at < start) continue;
      if (end != null && l.at >= end) break;
      final line = {'at_sec': l.at.inSeconds, 'text': l.text};
      final size = jsonEncode(line).length + 1;
      if (used + size > budget && lines.isNotEmpty) {
        resumeAt = l.at;
        break;
      }
      used += size;
      lines.add(line);
    }
    return ToolAnswer.data(ToolAnswer.sourceTranscript, {
      'clip': clip.id,
      'title': clip.title,
      'text': 'screen',
      'lines': lines,
      if (read.lines.isEmpty)
        'screen_note': 'Nothing is written on this clip\'s screen.',
      if (resumeAt != null) 'continue_from_sec': resumeAt.inSeconds,
    });
  }

  /// The clip and one of its transcripts: [language] when it has it,
  /// otherwise the first the snapshot lists. Exactly one of the error and
  /// the pair is set.
  Future<(SnapshotClip?, ToolAnswer?, Transcript?)> _transcriptOf(
    String id,
    String? language,
  ) async {
    if (language != null && !languageCode.hasMatch(language)) {
      return (
        null,
        const ToolAnswer.error(
          'A language is a code such as "en" or "ar". Leave it out to get '
          'the clip\'s first transcript.',
        ),
        null,
      );
    }
    final clip = await library.clip(id);
    if (clip == null) return (null, ToolAnswer.notInScope, null);
    final all = await library.transcriptsOf(clip);
    if (all.isEmpty) {
      // Not "has none": the server may keep subtitles beside the file,
      // which only preparing reads.
      final prepare = (await library.snapshot()).prepare;
      return (
        null,
        ToolAnswer.error(
          'MeTube Ember has no transcript saved for this clip yet. '
          '${prepare ? 'metube_prepare_clip reads the subtitles the server '
                    'keeps beside the file, or transcribes the speech. ' : ''}'
          'Its title and details are in metube_get_card.',
        ),
        null,
      );
    }
    final wanted = language == null ? null : Transcript.baseLanguage(language);
    final t = all.firstWhere(
      (x) => x.language == wanted,
      orElse: () => all.first,
    );
    if (wanted != null && t.language != wanted) {
      return (
        null,
        ToolAnswer.error(
          'This clip has no transcript in "$wanted". It has: '
          '${all.map((x) => x.language).join(', ')}.',
        ),
        null,
      );
    }
    return (clip, null, t);
  }
}
