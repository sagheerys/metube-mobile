import 'package:mt_transcripts/offline.dart' show timedLink;

import 'course_models.dart';

/// The words a course's Markdown is written with, in the app's language.
typedef CourseWords = ({
  /// "Lesson 4 · 12:30", for a moment a guide rests on.
  String Function(int lesson, String clock) cite,

  /// What an index line says for a lesson with no summary.
  String noSummary,

  /// The last lines: who wrote a guide and from what, or that the index
  /// was gathered from summaries. Empty lines are left out.
  List<String> footer,
});

/// The course index as Markdown: each lesson under its number, title and
/// length, what it covers, and its key moments as links to those seconds.
String courseIndexMarkdown({
  required String title,
  required String meta,
  required List<CourseEntry> entries,
  required String Function(Duration at) clock,
  required CourseWords words,
}) {
  final b = StringBuffer()
    ..writeln('# ${title.trim()}')
    ..writeln()
    ..writeln(meta.trim());
  for (final e in entries) {
    final length = e.lesson.duration == null
        ? ''
        : ' (${clock(e.lesson.duration!)})';
    b
      ..writeln()
      ..writeln(
        '## ${e.number}. [${e.lesson.title.trim()}](${e.lesson.url})$length',
      )
      ..writeln();
    if (!e.summarised) {
      b.writeln('_${words.noSummary}_');
      continue;
    }
    b.writeln(e.covers);
    for (final p in e.points) {
      b.writeln(
        '- [${clock(p.at)}](${timedLink(e.lesson.url, p.at)}) ${p.text.trim()}',
      );
    }
  }
  _footer(b, words.footer);
  return b.toString();
}

/// A written guide as Markdown: each part under its heading, then its
/// moments as links ("Lesson 4 · 12:30") to the second in that lesson.
String courseGuideMarkdown({
  required String title,
  required String heading,
  required CourseGuide guide,
  required List<CourseLesson> lessons,
  required String Function(Duration at) clock,
  required CourseWords words,
}) {
  final b = StringBuffer()
    ..writeln('# ${title.trim()}')
    ..writeln()
    ..writeln('## ${heading.trim()}');
  for (final s in guide.sections) {
    b.writeln();
    if (s.title case final t?) b.writeln('### ${t.trim()}');
    final links = [
      for (final c in s.cites)
        if (c.lesson >= 1 && c.lesson <= lessons.length)
          '[${words.cite(c.lesson, clock(c.at))}]'
              '(${timedLink(lessons[c.lesson - 1].url, c.at)})',
    ];
    b.writeln(
      links.isEmpty ? s.text.trim() : '${s.text.trim()} (${links.join(', ')})',
    );
  }
  _footer(b, words.footer);
  return b.toString();
}

void _footer(StringBuffer b, List<String> lines) {
  final foot = [
    for (final l in lines)
      if (l.trim().isNotEmpty) l.trim(),
  ];
  if (foot.isEmpty) return;
  b
    ..writeln()
    ..writeln('---')
    ..writeln();
  for (final l in foot) {
    b.writeln('_${l}_');
  }
}
