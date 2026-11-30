import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../reading/reading_export.dart';
import '../reading/reading_pdf.dart' show loadReadingFonts;
import 'ask_answer_view.dart' show askClock;
import 'course_data.dart';
import 'course_pdf.dart';

/// The forms a course is shared in.
enum CourseShare { markdown, pdf, anki }

/// "Share course summary": the tab shown as text or a document, or the
/// review cards for Anki once they are written, through the phone's share
/// sheet. The guide when it is written, the index otherwise.
Future<void> shareCourse(
  BuildContext context,
  WidgetRef ref,
  CourseView view,
  CourseTemplate? tab,
) async {
  final l = context.mtl;
  final cardsMade = await ref.read(
    courseGuideProvider((view.key, CourseTemplate.cards)).future,
  );
  if (!context.mounted) return;
  final form = await showMTSheet<CourseShare>(
    context: context,
    useRootNavigator: true,
    builder: (sheet) => Padding(
      padding: EdgeInsets.fromLTRB(
        MTSpace.pagePad,
        MTSpace.lg,
        MTSpace.pagePad,
        mtSheetBottomPad(sheet),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MTSectionHeader(title: l.courseTitle),
          for (final (form, title, hint, on) in [
            (
              CourseShare.markdown,
              l.desktopExportMarkdown,
              l.courseExportMarkdownHint,
              true,
            ),
            (CourseShare.pdf, l.desktopExportPdf, l.courseExportPdfHint, true),
            (
              CourseShare.anki,
              l.courseExportAnki,
              l.courseExportAnkiHint,
              cardsMade != null,
            ),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: on,
              title: Text(title),
              subtitle: Text(hint),
              onTap: () => Navigator.of(sheet).pop(form),
            ),
        ],
      ),
    ),
  );
  if (form == null || !context.mounted) return;
  final which = form == CourseShare.anki ? CourseTemplate.cards : tab;
  final made = which == null
      ? null
      : await ref.read(courseGuideProvider((view.key, which)).future);
  final guide = made == null ? null : CourseGuide.fromJson(made.data);
  if (!context.mounted) return;
  if (form == CourseShare.anki && guide == null) return;
  String clock(Duration at) => askClock(at.inSeconds);
  final written = made != null && guide != null && which != null;
  final part = written ? _name(l, which) : l.courseIndex;
  final title = '${l.courseTitle} · ${view.name}';
  final day = written
      ? mtWesternDigits(
          MaterialLocalizations.of(context)
              .formatShortMonthDay(made.createdAt.toLocal()),
        )
      : '';
  final CourseWords words = (
    cite: (lesson, at) => l.courseCite(mtWesternDigits('$lesson'), at),
    noSummary: l.courseNoSummary,
    footer: written
        ? [
            l.aiSummaryMade(made.model, day),
            l.courseFromSummaries(guide.lessons.length),
          ]
        : [l.courseIndexNotePhone],
  );
  final meta = mtMetaLine([
    l.courseLessons(view.lessons.length),
    l.courseSummarisedCount(view.summarised),
  ]);
  final fallback = Directionality.of(context);
  switch (form) {
    case CourseShare.markdown:
      final text = written
          ? courseGuideMarkdown(
              title: title,
              heading: part,
              guide: guide,
              lessons: view.lessons,
              clock: clock,
              words: words,
            )
          : courseIndexMarkdown(
              title: title,
              meta: meta,
              entries: courseIndex(view.lessons),
              clock: clock,
              words: words,
            );
      await Share.share(withoutMarks(text), subject: title);
    case CourseShare.pdf:
      final bytes = await coursePdfOf(
        fonts: await loadReadingFonts(),
        title: '$title · $part',
        meta: meta,
        blocks: written
            ? courseGuideBlocks(
                guide: guide,
                lessons: view.lessons,
                clock: clock,
                words: words,
              )
            : courseIndexBlocks(
                entries: courseIndex(view.lessons),
                clock: clock,
                words: words,
              ),
        footer: words.footer,
        fallback: fallback,
      );
      await _shareFile('${view.name} - $part', 'pdf', bytes: bytes);
    case CourseShare.anki:
      final text = courseAnkiText(
        cards: guide!,
        lessons: view.lessons,
        clock: clock,
        words: words,
      );
      await _shareFile('${view.name} - $part', 'txt', text: withoutMarks(text));
  }
}

String _name(MTLocalizations l, CourseTemplate t) => switch (t) {
  CourseTemplate.studyGuide => l.courseStudyGuide,
  CourseTemplate.faq => l.courseFaq,
  CourseTemplate.brief => l.courseBrief,
  CourseTemplate.cards => l.courseCards,
};

/// Writes a file in the app's temporary folder and hands it to the share
/// sheet, named as the reading page names its exports.
Future<void> _shareFile(
  String name,
  String extension, {
  List<int>? bytes,
  String? text,
}) async {
  final md = exportName(name, ReadingExport.markdown);
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/${md.substring(0, md.length - 3)}.$extension');
  if (bytes != null) {
    await file.writeAsBytes(bytes);
  } else {
    await file.writeAsString(text ?? '');
  }
  await Share.shareXFiles([XFile(file.path)]);
}
