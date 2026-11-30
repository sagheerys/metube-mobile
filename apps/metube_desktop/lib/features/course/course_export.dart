import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/course_data.dart';
import '../../data/folders_data.dart';
import '../reading/ask_answer_view.dart' show askClock;
import '../reading/reading_export.dart';
import '../stats/stats_page.dart' show westernDigits;
import 'course_guide_view.dart' show courseTemplateName;

/// Saves the tab shown as Markdown: the index, or the guide when it is
/// written (the index otherwise), each moment a link to its second.
Future<void> exportCourse(
  BuildContext context,
  WidgetRef ref,
  CourseView view,
  CourseTemplate? tab,
) async {
  final l = context.mtl;
  final title = '${l.courseTitle} · ${view.name}';
  String clock(Duration at) => askClock(at.inSeconds);
  final made = tab == null
      ? null
      : await ref.read(courseGuideProvider((view.key, tab)).future);
  final guide = made == null ? null : CourseGuide.fromJson(made.data);
  if (!context.mounted) return;
  final String text;
  final String part;
  if (made != null && guide != null && tab != null) {
    final day = westernDigits(
      MaterialLocalizations.of(context)
          .formatShortMonthDay(made.createdAt.toLocal()),
    );
    part = courseTemplateName(l, tab);
    text = courseGuideMarkdown(
      title: title,
      heading: part,
      guide: guide,
      lessons: view.lessons,
      clock: clock,
      words: (
        cite: (lesson, at) => l.courseCite(westernDigits('$lesson'), at),
        noSummary: l.courseNoSummary,
        footer: [
          l.aiSummaryMade(made.model, day),
          l.courseFromSummaries(guide.lessons.length),
        ],
      ),
    );
  } else {
    part = l.courseIndex;
    text = courseIndexMarkdown(
      title: title,
      meta: mtMetaLine([
        l.courseLessons(view.lessons.length),
        l.courseSummarisedCount(view.summarised),
      ]),
      entries: courseIndex(view.lessons),
      clock: clock,
      words: (
        cite: (lesson, at) => l.courseCite(westernDigits('$lesson'), at),
        noSummary: l.courseNoSummary,
        footer: [l.courseIndexNoteComputer],
      ),
    );
  }
  final name = exportName('${view.name} - $part', ReadingExport.markdown);
  final folders = ref.read(desktopFoldersProvider);
  final saved = await folders.saveText(name: name, text: withoutMarks(text));
  if (saved == null || !context.mounted) return;
  showMTNotice(
    context,
    message: l.desktopExported(name),
    actionLabel: l.desktopShowInFolder,
    onAction: () => unawaited(folders.reveal(saved)),
  );
}
