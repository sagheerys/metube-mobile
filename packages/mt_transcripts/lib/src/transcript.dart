/// One word of a line, from the moment it is said.
class TranscriptWord {
  const TranscriptWord(this.start, this.text);

  final Duration start;
  final String text;
}

/// The line being said at [position]: the last one begun by then, found
/// by halving. Null before the first line. [segments] are in time order,
/// as every reader writes them.
///
/// Shared by every view that follows playback, so the phone's transcript
/// sheet and the Windows side panel light the same line.
int? segmentAt(List<TranscriptSegment> segments, Duration position) {
  int? found;
  var low = 0, high = segments.length - 1;
  while (low <= high) {
    final middle = (low + high) >> 1;
    if (segments[middle].start <= position) {
      found = middle;
      low = middle + 1;
    } else {
      high = middle - 1;
    }
  }
  return found;
}

/// One timed line of speech.
class TranscriptSegment {
  const TranscriptSegment({
    required this.start,
    required this.end,
    required this.text,
    this.words,
  });

  final Duration start;
  final Duration end;
  final String text;

  /// When each word is said, where the subtitles tell it: YouTube's
  /// automatic captions do, a creator's own track does not. Null then, and
  /// the line is shown whole.
  final List<TranscriptWord>? words;

  /// `w` is new and optional: an older app reading this file skips the key
  /// it does not know, and one without it reads as no word timing.
  Map<String, Object> toJson() => {
    's': start.inMilliseconds,
    'e': end.inMilliseconds,
    't': text,
    if (words case final words?)
      'w': [
        for (final w in words) [w.start.inMilliseconds, w.text],
      ],
  };

  static TranscriptSegment? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final s = raw['s'], e = raw['e'], t = raw['t'];
    if (s is! int || e is! int || t is! String) return null;
    return TranscriptSegment(
      start: Duration(milliseconds: s),
      end: Duration(milliseconds: e),
      text: t,
      words: _words(raw['w']),
    );
  }

  static List<TranscriptWord>? _words(Object? raw) {
    if (raw is! List) return null;
    final words = [
      for (final pair in raw)
        if (pair case [final int at, final String text])
          TranscriptWord(Duration(milliseconds: at), text),
    ];
    return words.isEmpty ? null : words;
  }
}

/// A clip's transcript, as stored on the phone.
///
/// It is written once and never edited: fetching it again yields a new one
/// that replaces the file. So two devices can never disagree about one
/// transcript, only hold two equally valid ones, which is what makes
/// carrying them between devices a plain copy.
class Transcript {
  const Transcript({
    required this.canonicalUrl,
    required this.language,
    required this.source,
    required this.fetchedAt,
    required this.segments,
    this.reader = 1,
    this.model,
    this.from,
    this.approxTiming = false,
  });

  /// The format written by this code. A reader meeting a higher number
  /// skips the file rather than misreading it.
  static const schema = 1;

  /// [source] of subtitles the platform or the server supplied.
  static const captions = 'captions';

  /// [source] of text a speech model wrote from the clip's audio. Told
  /// apart because it is less accurate, above all in dialects, and a
  /// reader is owed that warning.
  static const speech = 'asr';

  /// [source] of a translation a model wrote from another transcript.
  static const translation = 'translation';

  /// [source] of a translation a linked assistant wrote and the user
  /// accepted in the app. Kept beside the provider's [translation] of the
  /// same language rather than over it: two writers, two files.
  static const assistant = 'assistant';

  /// Whether a model wrote it rather than the platform or a person: what
  /// "erase everything AI made" removes, and the platform's text it never
  /// touches.
  bool get machineMade => modelWrote(source);

  /// Whether text from [source] was written by a model. Every other source
  /// is the platform's, whatever older code named it.
  static bool modelWrote(String source) =>
      source == speech || translated(source);

  /// Whether text from [source] is a translation of another transcript,
  /// whoever wrote it.
  static bool translated(String source) =>
      source == translation || source == assistant;

  /// The sources one language of a clip can hold at once, in the order a
  /// reader is offered them when nothing was chosen: the platform's text
  /// first, then what a model heard, then what a model translated, and
  /// last what an assistant translated.
  static const sources = [captions, speech, translation, assistant];

  /// Whether [a] and [b] name the same source: the platform's text under
  /// any of its names is one source.
  static bool sameSource(String a, String b) =>
      modelWrote(a) || modelWrote(b) ? a == b : true;

  /// The key of every piece of app data, as `/history` reports it.
  final String canonicalUrl;

  /// The language that was asked for, such as `ar` or `en`.
  final String language;

  /// Where the text came from, such as `captions`: a later source (speech
  /// recognition) must be told apart from subtitles.
  final String source;
  final DateTime fetchedAt;
  final List<TranscriptSegment> segments;

  /// The [SubtitleParser.version] that read it; 1 for files written before
  /// the number existed. A transcript read before words were kept is read
  /// again once, from its subtitle file, to gain them.
  final int reader;

  /// The model that wrote a machine-made transcript: the speech model of
  /// a [speech] one, such as `large-v3-turbo-q5_0`, or the language model
  /// of a [translation]; null for subtitles. Optional in the file, so an
  /// older app skips it and a file without it reads as null.
  final String? model;

  /// The language a [translation] was made from, such as `en`; null for
  /// every other transcript. Optional in the file, as [model] is.
  final String? from;

  /// The times were written by a model asked for them, not measured by a
  /// speech engine: near the words, not on them. Said beside the text, so
  /// a reader does not take a subtitle running early for a fault. Written
  /// to the file only when true, so an older app reads the rest unchanged.
  final bool approxTiming;

  bool get isEmpty => segments.isEmpty;

  /// Written by a speech model rather than read from subtitles.
  bool get isSpeech => source == speech;

  Map<String, Object> toJson() => {
    'schema': schema,
    'url': canonicalUrl,
    'lang': language,
    'source': source,
    'fetchedAt': fetchedAt.toUtc().toIso8601String(),
    'segments': [for (final s in segments) s.toJson()],
    'reader': reader,
    'model': ?model,
    'from': ?from,
    if (approxTiming) 'approx': true,
  };

  /// The language alone, as the app asks for it: `ar` from `ar-orig` or
  /// `ar-SA`. The first version of this code named a transcript after its
  /// subtitle file, `ar-orig` among them, which then showed as a language
  /// of its own beside `ar`.
  static String baseLanguage(String code) =>
      code.split('-').first.toLowerCase();

  /// Null for anything that is not a transcript this code can read.
  static Transcript? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final version = raw['schema'];
    if (version is! int || version > schema) return null;
    final url = raw['url'], lang = raw['lang'], source = raw['source'];
    final fetched = DateTime.tryParse('${raw['fetchedAt']}');
    final list = raw['segments'];
    if (url is! String || lang is! String || source is! String) return null;
    if (fetched == null || list is! List) return null;
    return Transcript(
      canonicalUrl: url,
      language: baseLanguage(lang),
      source: source,
      fetchedAt: fetched,
      segments: [for (final s in list) ?TranscriptSegment.fromJson(s)],
      reader: switch (raw['reader']) {
        final int r => r,
        _ => 1,
      },
      model: switch (raw['model']) {
        final String m when m.isNotEmpty => m,
        _ => null,
      },
      from: switch (raw['from']) {
        final String f when f.isNotEmpty => baseLanguage(f),
        _ => null,
      },
      approxTiming: raw['approx'] == true,
    );
  }
}
