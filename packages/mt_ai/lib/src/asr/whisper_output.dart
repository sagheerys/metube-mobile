import 'dart:convert';

import 'package:mt_transcripts/mt_transcripts.dart';

/// What a speech model heard in one clip, read from whisper.cpp's JSON
/// output (`-oj`) and cleaned of the lines such models are known to make
/// up.
class HeardSpeech {
  const HeardSpeech({required this.language, required this.segments});

  /// The language the model detected, base form (`ar`, `en`).
  final String language;
  final List<TranscriptSegment> segments;

  /// No speech survived: silence, music, or only made-up lines. A result,
  /// not a failure, and the clip is not offered again.
  bool get isSilent => segments.isEmpty;

  /// Null when [raw] is not whisper.cpp's JSON.
  static HeardSpeech? parse(String raw) {
    final Object? data;
    try {
      data = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (data is! Map) return null;
    final lines = data['transcription'];
    if (lines is! List) return null;
    final language = switch (data['result']) {
      {'language': final String l} when l.isNotEmpty => l,
      _ => switch (data['params']) {
        {'language': final String l} when l.isNotEmpty && l != 'auto' => l,
        _ => null,
      },
    };
    if (language == null) return null;
    final segments = <TranscriptSegment>[];
    for (final line in lines) {
      if (line case {
        'offsets': {'from': final int from, 'to': final int to},
        'text': final String text,
      }) {
        segments.add(
          TranscriptSegment(
            start: Duration(milliseconds: from),
            end: Duration(milliseconds: to),
            text: text.trim(),
          ),
        );
      }
    }
    final kept = cleanSpeech(segments);
    return HeardSpeech(
      language: Transcript.baseLanguage(language),
      segments: onlySignOffs(kept) ? const [] : kept,
    );
  }
}

/// The sign-offs a speech model writes over a clip of music or silence:
/// the last words of the videos it learnt from. Unlike [_madeUp], people
/// do say them, so a line is never dropped for being one; only a clip that
/// heard nothing else is taken as silent.
const _signOffs = <String>{
  'thank you',
  'thank you very much',
  'thank you for watching',
  'thanks for watching',
  'thanks',
  'you',
  'bye',
  'شكرا',
  'شكرا لكم',
  'شكرا جزيلا',
  'شكرا للمشاهدة',
  'شكرا على المشاهدة',
  'اشتركوا في القناة',
};

/// Whether every line heard is a sign-off. A clip whose whole speech is "Thank
/// you." is far more often a reel of music and on-screen text than one person
/// thanking: written down, that one line would hide the clip's real content
/// (its screen text) and be all a summary had to go on. Losing a lone real
/// "thank you" costs nothing worth reading.
bool onlySignOffs(List<TranscriptSegment> segments) =>
    segments.isNotEmpty &&
    segments.every((s) => _signOffs.contains(_plain(s.text)));

/// Lines a speech model writes when it hears music, silence or a fade-out:
/// subtitlers' credits it learnt from subtitled videos, and sound tags.
/// None of them is ever speech. Matched against a whole line once
/// punctuation is stripped, so a sentence that merely contains the words
/// is kept. Phrases people do say ("thanks for watching") are left alone:
/// the voice detector already keeps the model away from the silence that
/// breeds them, and dropping a real line is the worse mistake.
const _madeUp = <String>{
  'subtitles by the amara org community',
  'subtitles by the amara org',
  'transcription by castingwords',
  'ترجمة نانسي قنقر',
  'المترجم للقناة',
  'music',
  'applause',
  'laughter',
  'موسيقى',
  'موسيقى هادئة',
  'تصفيق',
  'ضحك',
};

final _punctuation = RegExp(r'[^\p{L}\p{N}\s]', unicode: true);
final _spaces = RegExp(r'\s+');

String _plain(String text) => text
    .toLowerCase()
    .replaceAll(_punctuation, ' ')
    .replaceAll(_spaces, ' ')
    .trim();

/// Drops empty and made-up lines, and a line repeated back to back: the
/// model's other known fault is looping on one line through a quiet
/// stretch. The repeat is folded into the first, which keeps its start and
/// takes the last one's end.
List<TranscriptSegment> cleanSpeech(List<TranscriptSegment> segments) {
  final out = <TranscriptSegment>[];
  for (final s in segments) {
    final plain = _plain(s.text);
    if (plain.isEmpty || _madeUp.contains(plain)) continue;
    if (out.isNotEmpty && _plain(out.last.text) == plain) {
      final first = out.removeLast();
      out.add(
        TranscriptSegment(start: first.start, end: s.end, text: first.text),
      );
      continue;
    }
    out.add(s);
  }
  return out;
}
