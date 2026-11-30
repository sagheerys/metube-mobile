import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/course_data.dart';
import '../../data/folders_data.dart';
import '../reading/ask_answer_view.dart' show askClock;
import '../reading/reading_export.dart';
import '../reading/reading_pdf.dart' show loadReadingFonts;
import '../stats/stats_page.dart' show westernDigits;
import 'course_guide_view.dart' show courseTemplateName;
import 'course_pdf.dart';

/// The forms a course is saved in.
enum CourseExport {
  /// Text, each moment a link to its second.
  markdown('md'),

  /// A document to print or keep.
  pdf('pdf'),

  /// The review cards as a file Anki imports.
  anki('txt');

  const CourseExport(this.extension);

  final String extension;
}

/// What the tab shown holds, ready to save: its name, its guide when one
/// is written (the index otherwise), and the words its files are made with.
typedef _Part = ({
  String name,
  Artifact? made,
  CourseGuide? guide,
  CourseWords words,
});

Future<_Part> _part(
  BuildContext context,
  WidgetRef ref,
  CourseView view,
  CourseTemplate? tab,
) async {
  final l = context.mtl;
  final made = tab == null
      ? null
      : await ref.read(courseGuideProvider((view.key, tab)).future);
  final guide = made == null ? null : CourseGuide.fromJson(made.data);
  final written = made != null && guide != null && tab != null;
  String day(DateTime at) => westernDigits(
    MaterialLocalizations.of(context).formatShortMonthDay(at.toLocal()),
  );
  return (
    name: written ? courseTemplateName(l, tab) : l.courseIndex,
    made: written ? made : null,
    guide: written ? guide : null,
    words: (
      cite: (lesson, at) => l.courseCite(westernDigits('$lesson'), at),
      noSummary: l.courseNoSummary,
      footer: written
          ? [
              l.aiSummaryMade(made.model, day(made.createdAt)),
              l.courseFromSummaries(guide.lessons.length),
            ]
          : [l.courseIndexNoteComputer],
    ),
  );
}

/// Saves the tab shown as [form]: the index, or the guide when it is
/// written (the index otherwise). Anki takes the review cards alone.
Future<void> exportCourse(
  BuildContext context,
  WidgetRef ref,
  CourseView view,
  CourseTemplate? tab,
  CourseExport form,
) async {
  final l = context.mtl;
  final title = '${l.courseTitle} · ${view.name}';
  final fallback = Directionality.of(context);
  String clock(Duration at) => askClock(at.inSeconds);
  final part = await _part(
    context,
    ref,
    view,
    form == CourseExport.anki ? CourseTemplate.cards : tab,
  );
  if (!context.mounted) return;
  final guide = part.guide;
  if (form == CourseExport.anki && guide == null) return;
  final meta = mtMetaLine([
    l.courseLessons(view.lessons.length),
    l.courseSummarisedCount(view.summarised),
  ]);
  final name = '${view.name} - ${part.name}';
  final folders = ref.read(desktopFoldersProvider);
  final String? saved;
  final String file;
  switch (form) {
    case CourseExport.pdf:
      file = _fileName(name, form);
      final blocks = guide == null
          ? courseIndexBlocks(
              entries: courseIndex(view.lessons),
              clock: clock,
              words: part.words,
            )
          : courseGuideBlocks(
              guide: guide,
              lessons: view.lessons,
              clock: clock,
              words: part.words,
            );
      final bytes = await coursePdfOf(
        fonts: await loadReadingFonts(),
        title: '$title · ${part.name}',
        meta: meta,
        blocks: blocks,
        footer: part.words.footer,
        fallback: fallback,
      );
      saved = await folders.saveBytes(name: file, bytes: bytes);
    case CourseExport.anki:
      file = _fileName(name, form);
      saved = await folders.saveText(
        name: file,
        text: withoutMarks(
          courseAnkiText(
            cards: guide!,
            lessons: view.lessons,
            clock: clock,
            words: part.words,
          ),
        ),
      );
    case CourseExport.markdown:
      file = exportName(name, ReadingExport.markdown);
      final text = guide == null
          ? courseIndexMarkdown(
              title: title,
              meta: meta,
              entries: courseIndex(view.lessons),
              clock: clock,
              words: part.words,
            )
          : courseGuideMarkdown(
              title: title,
              heading: part.name,
              guide: guide,
              lessons: view.lessons,
              clock: clock,
              words: part.words,
            );
      saved = await folders.saveText(name: file, text: withoutMarks(text));
  }
  if (saved == null || !context.mounted) return;
  showMTNotice(
    context,
    message: l.desktopExported(file),
    actionLabel: l.desktopShowInFolder,
    onAction: () => unawaited(folders.reveal(saved!)),
  );
}

/// The reading room's file name, with [form]'s extension.
String _fileName(String name, CourseExport form) {
  final md = exportName(name, ReadingExport.markdown);
  return '${md.substring(0, md.length - 3)}.${form.extension}';
}
