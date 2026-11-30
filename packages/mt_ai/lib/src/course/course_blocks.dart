import 'package:mt_transcripts/offline.dart' show timedLink;

import 'course_markdown.dart' show CourseWords;
import 'course_models.dart';

/// A link to a moment: what it says ("4:15", "Lesson 2 · 4:15") and where.
typedef CourseLink = ({String label, String url});

/// One block of a course document, the shape a PDF is laid out from: a
/// heading or none, its text, and the moments it links to.
final class CourseBlock {
  const CourseBlock({this.heading, required this.text, this.links = const []});

  final String? heading;
  final String text;
  final List<CourseLink> links;
}

/// The index as blocks: a lesson's number and title as the heading, what
/// it covers, and its key moments, each with what is said there.
List<CourseBlock> courseIndexBlocks({
  required List<CourseEntry> entries,
  required String Function(Duration at) clock,
  required CourseWords words,
}) => [
  for (final e in entries)
    CourseBlock(
      heading: '${e.number}. ${e.lesson.title.trim()}',
      text: e.covers ?? words.noSummary,
      links: [
        for (final p in e.points)
          (
            label: '${clock(p.at)}  ${p.text.trim()}',
            url: timedLink(e.lesson.url, p.at),
          ),
      ],
    ),
];

/// A written guide as blocks, its moments named by lesson and time.
List<CourseBlock> courseGuideBlocks({
  required CourseGuide guide,
  required List<CourseLesson> lessons,
  required String Function(Duration at) clock,
  required CourseWords words,
}) => [
  for (final s in guide.sections)
    CourseBlock(
      heading: s.title,
      text: s.text,
      links: _links(s, lessons, clock, words),
    ),
];

List<CourseLink> _links(
  CourseSection s,
  List<CourseLesson> lessons,
  String Function(Duration at) clock,
  CourseWords words,
) => [
  for (final c in s.cites)
    if (c.lesson >= 1 && c.lesson <= lessons.length)
      (
        label: words.cite(c.lesson, clock(c.at)),
        url: timedLink(lessons[c.lesson - 1].url, c.at),
      ),
];

/// The review cards as a file Anki imports: one card a line, the question
/// on the front, the answer and its moment as a link on the back. The
/// header lines tell Anki the separator and that the fields hold HTML.
String courseAnkiText({
  required CourseGuide cards,
  required List<CourseLesson> lessons,
  required String Function(Duration at) clock,
  required CourseWords words,
}) {
  final b = StringBuffer()
    ..writeln('#separator:tab')
    ..writeln('#html:true')
    ..writeln('#columns:Front\tBack');
  for (final s in cards.sections) {
    final front = _field(s.title ?? s.text);
    final back = [
      _field(s.text),
      for (final link in _links(s, lessons, clock, words))
        '<a href="${_attr(link.url)}">${_field(link.label)}</a>',
    ].join('<br>');
    b.writeln('$front\t$back');
  }
  return b.toString();
}

/// Text as one HTML field: no tab or line break to cut the card, and
/// nothing read as markup.
String _field(String text) => text
    .trim()
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll(RegExp(r'[\t\r\n]+'), ' ');

String _attr(String url) => url.replaceAll('"', '%22');
