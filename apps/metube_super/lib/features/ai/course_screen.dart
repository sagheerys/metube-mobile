import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/mt_media.dart' show MTPanelTab;
import 'package:mt_ui/mt_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../settings/settings_sections.dart';
import 'ask_answer_view.dart' show askClock;
import 'ask_parts.dart';
import 'card_data.dart';
import 'course_data.dart';
import 'course_parts.dart';

/// The heading of [template] in the reader's language.
String courseTemplateName(MTLocalizations l, CourseTemplate template) =>
    switch (template) {
      CourseTemplate.studyGuide => l.courseStudyGuide,
      CourseTemplate.faq => l.courseFaq,
      CourseTemplate.brief => l.courseBrief,
    };

/// "Course summary" of a saved list on the phone: the index first, at no
/// cost, then the guides written from the lessons' summaries on request,
/// and the Markdown shared from the bar.
class CourseScreen extends ConsumerStatefulWidget {
  const CourseScreen({super.key, required this.listId});

  final String listId;

  @override
  ConsumerState<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends ConsumerState<CourseScreen> {
  /// Null is the index; otherwise the guide shown.
  CourseTemplate? _tab;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final view = ref.watch(courseViewProvider(widget.listId)).valueOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.courseTitle),
        actions: [
          if (view != null && view.summarised > 0)
            IconButton(
              tooltip: l.desktopExportMarkdown,
              onPressed: () => unawaited(_share(view)),
              icon: const MTIcon(MTIcons.share),
            ),
        ],
      ),
      body: view == null
          ? const Center(child: MTSpinner())
          : MTReadableWidth(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  MTSpace.pagePad,
                  0,
                  MTSpace.pagePad,
                  MTSpace.xl + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Text(
                    mtMetaLine([
                      view.name,
                      l.courseLessons(view.lessons.length),
                      l.courseSummarisedCount(view.summarised),
                    ]),
                    style: text.bodySmall?.copyWith(color: p.ink3),
                  ),
                  const SizedBox(height: MTSpace.md),
                  if (view.summarised == 0)
                    MTEmptyState(
                      title: l.courseNoneTitle,
                      message: '${l.courseNoneBody} ${l.courseMissingWhere}',
                    )
                  else ...[
                    Wrap(
                      spacing: MTSpace.xs,
                      runSpacing: MTSpace.xs,
                      children: [
                        for (final (tab, label) in [
                          (null, l.courseIndex),
                          (CourseTemplate.studyGuide, l.courseStudyGuide),
                          (CourseTemplate.faq, l.courseFaq),
                          (CourseTemplate.brief, l.courseBrief),
                        ])
                          MTPanelTab(
                            icon: tab == null ? MTIcons.list : MTIcons.summary,
                            label: label,
                            selected: _tab == tab,
                            onTap: () => setState(() => _tab = tab),
                          ),
                      ],
                    ),
                    const SizedBox(height: MTSpace.lg),
                    if (_tab case final template?)
                      _Guide(view: view, template: template)
                    else
                      CourseIndexList(view: view),
                  ],
                ],
              ),
            ),
    );
  }

  /// The tab shown as Markdown, through the phone's share sheet: the
  /// guide when it is written, the index otherwise.
  Future<void> _share(CourseView view) async {
    final l = context.mtl;
    final title = '${l.courseTitle} · ${view.name}';
    String clock(Duration at) => askClock(at.inSeconds);
    final tab = _tab;
    final made = tab == null
        ? null
        : await ref.read(courseGuideProvider((view.key, tab)).future);
    final guide = made == null ? null : CourseGuide.fromJson(made.data);
    if (!mounted) return;
    final CourseWords words = (
      cite: (lesson, at) => l.courseCite(mtWesternDigits('$lesson'), at),
      noSummary: l.courseNoSummary,
      footer: made == null || guide == null
          ? [l.courseIndexNotePhone]
          : [
              l.aiSummaryMade(made.model, _day(made.createdAt)),
              l.courseFromSummaries(guide.lessons.length),
            ],
    );
    final text = made != null && guide != null && tab != null
        ? courseGuideMarkdown(
            title: title,
            heading: courseTemplateName(l, tab),
            guide: guide,
            lessons: view.lessons,
            clock: clock,
            words: words,
          )
        : courseIndexMarkdown(
            title: title,
            meta: mtMetaLine([
              l.courseLessons(view.lessons.length),
              l.courseSummarisedCount(view.summarised),
            ]),
            entries: courseIndex(view.lessons),
            clock: clock,
            words: words,
          );
    await Share.share(text, subject: title);
  }

  String _day(DateTime at) => mtWesternDigits(
    MaterialLocalizations.of(context).formatShortMonthDay(at.toLocal()),
  );
}

/// One guide: its cost before the button, then its parts with their lesson
/// moments, the mark of what wrote it, and a word when lessons changed.
class _Guide extends ConsumerWidget {
  const _Guide({required this.view, required this.template});

  final CourseView view;
  final CourseTemplate template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final of = (view.key, template);
    final writing = ref.watch(courseWritingProvider(of));
    final made = ref.watch(courseGuideProvider(of)).valueOrNull;
    final guide = made == null ? null : CourseGuide.fromJson(made.data);
    final talk = ref.read(courseWritingProvider(of).notifier);
    void write() => unawaited(talk.write(view));
    if (writing.busy) {
      return Row(
        children: [
          const MTSpinner(size: 18),
          const SizedBox(width: MTSpace.sm),
          Expanded(child: Text(l.courseWriting)),
          TextButton(onPressed: talk.stop, child: Text(l.askStop)),
        ],
      );
    }
    if (writing.failure case final f?) {
      return courseFailed(context, ref, f, write);
    }
    if (made == null || guide == null) {
      return CourseNotYet(view: view, template: template, onWrite: write);
    }
    final day = mtWesternDigits(
      MaterialLocalizations.of(context)
          .formatShortMonthDay(made.createdAt.toLocal()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (guide.staleFor(view.lessons)) ...[
          MTWarningBox(
            message: l.courseStale,
            actionLabel: l.courseUpdate,
            onAction: write,
          ),
          const SizedBox(height: MTSpace.md),
        ],
        for (final section in guide.sections) ...[
          if (section.title case final t?) ...[
            Text(
              t,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: MTSpace.xxs),
          ],
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: section.text),
                for (final c in section.cites) ...[
                  const TextSpan(text: ' '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: CourseMoment(
                      label: l.courseCite(
                        mtWesternDigits('${c.lesson}'),
                        askClock(c.at.inSeconds),
                      ),
                      onTap: () =>
                          unawaited(playLesson(context, view, c.lesson, c.at)),
                    ),
                  ),
                ],
              ],
            ),
            style: text.bodyMedium?.copyWith(color: p.ink, height: 1.7),
          ),
          const SizedBox(height: MTSpace.md),
        ],
        Divider(height: MTSpace.lg, color: p.line),
        Text(
          mtMetaLine([
            l.aiSummaryMade(made.model, day),
            l.courseFromSummaries(guide.lessons.length),
          ]),
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: write,
            icon: const MTIcon(MTIcons.refresh, size: 18),
            label: Text(l.courseRewrite),
          ),
        ),
      ],
    );
  }
}

/// A guide that could not be written: why, and the way on.
Widget courseFailed(
  BuildContext context,
  WidgetRef ref,
  AiFailure failure,
  VoidCallback retry,
) => AskFailed(
  question: '',
  failure: failure,
  local: ref.read(cardProviderProvider)?.settings.local ?? false,
  onRetry: retry,
  onProvider: () {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(SettingsPane.provider.route);
  },
);
