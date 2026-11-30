import '../card/clip_card.dart';

/// One lesson of a course: a clip of the list or folder, in its order,
/// with its summary when it has one.
final class CourseLesson {
  const CourseLesson({
    required this.url,
    required this.title,
    this.duration,
    this.card,
  });

  final String url;
  final String title;
  final Duration? duration;
  final ClipCard? card;
}

/// A lesson's line in the course index: what it covers, in one sentence,
/// and its key moments. A lesson with no summary has neither.
final class CourseEntry {
  const CourseEntry({
    required this.number,
    required this.lesson,
    this.covers,
    this.points = const [],
  });

  /// From 1, in the course's order.
  final int number;
  final CourseLesson lesson;
  final String? covers;
  final List<CardPoint> points;

  bool get summarised => covers != null;
}

/// The key moments the index shows for a lesson: enough to find one's way,
/// few enough to read the course at a glance.
const courseIndexPoints = 3;

/// The longest "what it covers" line, cut at a word.
const _coversChars = 220;

final _sentenceEnd = RegExp(r'[.!?؟](\s|$)');

/// The course index, gathered on the device from the lessons' summaries:
/// nothing is sent, and it costs nothing.
List<CourseEntry> courseIndex(List<CourseLesson> lessons) => [
  for (final (i, lesson) in lessons.indexed)
    switch (lesson.card) {
      final card? => CourseEntry(
        number: i + 1,
        lesson: lesson,
        covers: _firstSentence(card.summary),
        points: card.points.take(courseIndexPoints).toList(),
      ),
      null => CourseEntry(number: i + 1, lesson: lesson),
    },
];

String _firstSentence(String text) {
  final t = text.trim();
  final end = _sentenceEnd.firstMatch(t);
  final first = end == null ? t : t.substring(0, end.start + 1);
  if (first.length <= _coversChars) return first;
  final cut = first.lastIndexOf(' ', _coversChars);
  return '${first.substring(0, cut > 0 ? cut : _coversChars)}…';
}

/// One clip as the course test sees it: sound alone or a video, and
/// whether it has words to work from (a transcript or a summary).
typedef CourseClip = ({bool audio, bool spoken});

/// The fewest clips with words for a list to read as a course.
const courseSpokenAtLeast = 2;

/// Whether [clips] look like a course rather than, say, songs: at least
/// [courseSpokenAtLeast] of them have words, and no more than half are
/// sound alone. A list of music fails both, with nothing set by hand.
bool courseLikely(Iterable<CourseClip> clips) {
  var all = 0, audio = 0, spoken = 0;
  for (final c in clips) {
    all++;
    if (c.audio) audio++;
    if (c.spoken) spoken++;
  }
  return spoken >= courseSpokenAtLeast && audio * 2 <= all;
}

/// What a course is made from: a saved list or a folder of the library.
/// Its key names the course's written guides in the store.
String courseKey({String? listId, String? folder}) =>
    listId != null ? 'course:list:$listId' : 'course:folder:$folder';

/// The guides written for a course from its lessons' summaries.
enum CourseTemplate {
  studyGuide('coursestudy'),
  faq('coursefaq'),
  brief('coursebrief'),

  /// Review cards: a question as each part's heading, its short answer as
  /// the text, resting on one lesson moment.
  cards('coursecards');

  const CourseTemplate(this.kind);

  /// The kind its guides are kept under, one file per course and language.
  final String kind;

  static CourseTemplate? ofKind(String kind) =>
      values.where((t) => t.kind == kind).firstOrNull;
}

/// Where a sentence of a guide rests: a lesson, from 1, and a moment its
/// summary named.
typedef CourseCite = ({int lesson, Duration at});

/// One part of a written guide: a heading (a question, in the FAQ) or
/// none, its text, and the lesson moments it rests on.
final class CourseSection {
  const CourseSection({this.title, required this.text, this.cites = const []});

  final String? title;
  final String text;
  final List<CourseCite> cites;

  Map<String, Object?> toJson() => {
    'title': title,
    'text': text,
    'cites': [
      for (final c in cites) {'lesson': c.lesson, 'at': c.at.inSeconds},
    ],
  };

  static CourseSection? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final text = raw['text'];
    if (text is! String || text.trim().isEmpty) return null;
    final title = raw['title'];
    return CourseSection(
      title: title is String && title.trim().isNotEmpty ? title : null,
      text: text,
      cites: [
        for (final c in raw['cites'] is List ? raw['cites'] as List : [])
          if (c is Map && c['lesson'] is int && c['at'] is int)
            (lesson: c['lesson'] as int, at: Duration(seconds: c['at'] as int)),
      ],
    );
  }
}

/// A written guide: its parts, and the lessons it was written from, by
/// address, so a lesson summarised or added since says it is out of date.
final class CourseGuide {
  const CourseGuide({required this.sections, required this.lessons});

  final List<CourseSection> sections;
  final List<String> lessons;

  /// Out of date: a lesson with a summary now that it was not written
  /// from, or one it was written from that is gone from the course.
  bool staleFor(List<CourseLesson> now) {
    final summarised = {
      for (final l in now)
        if (l.card != null) l.url,
    };
    return summarised.difference(lessons.toSet()).isNotEmpty ||
        lessons.toSet().difference(summarised).isNotEmpty;
  }

  Map<String, Object?> toJson() => {
    'sections': [for (final s in sections) s.toJson()],
    'lessons': lessons,
  };

  static CourseGuide? fromJson(Map<String, Object?> data) {
    final sections = [
      for (final s in data['sections'] is List ? data['sections'] as List : [])
        ?CourseSection.fromJson(s),
    ];
    if (sections.isEmpty) return null;
    return CourseGuide(
      sections: sections,
      lessons: [
        for (final u in data['lessons'] is List ? data['lessons'] as List : [])
          if (u is String) u,
      ],
    );
  }
}
