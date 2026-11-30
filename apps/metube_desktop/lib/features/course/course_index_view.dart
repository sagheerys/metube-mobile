import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/batch_plan.dart' show BatchTask, BatchWhere;
import '../../data/ai/course_data.dart';
import '../ai/batch/batch_button.dart' show runBatchFlow;
import '../palette/palette_open.dart' show playFromMoment;
import '../reading/ask_answer_view.dart' show askClock;
import '../stats/stats_page.dart' show westernDigits;

/// Where a course's batch is asked from, for its dialog's title.
BatchWhere courseWhere(CourseSource source, String name) =>
    source.listId != null
    ? (scope: 'list:${source.listId}', label: name)
    : (scope: 'folder:${source.folder}', label: name);

/// Summarises [clips] through the library's batch: its dialog says how
/// many, what it costs and with which model, and nothing starts before an
/// answer.
void summariseLessons(
  BuildContext context,
  WidgetRef ref,
  CourseSource source,
  CourseView view,
  List<LibraryItem> clips,
) => unawaited(
  runBatchFlow(
    context,
    ref,
    BatchTask.summary,
    courseWhere(source, view.name),
    clips,
  ),
);

/// Plays [view]'s lesson [number] from [at].
void playLesson(
  BuildContext context,
  WidgetRef ref,
  CourseView view,
  int number,
  Duration at,
) {
  if (number < 1 || number > view.items.length) return;
  final item = view.items[number - 1];
  if (item == null) return;
  unawaited(playFromMoment(ref, GoRouter.of(context), item, at));
}

/// The course index: each lesson with what it covers and its key moments,
/// a tap on one playing the lesson from there. Gathered on this computer
/// from the summaries; a lesson without one says so and offers its own.
class CourseIndexView extends ConsumerWidget {
  const CourseIndexView({super.key, required this.view, required this.source});

  final CourseView view;
  final CourseSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final missing = view.unsummarised;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (missing.isNotEmpty) ...[
          MTWarningBox(
            message: l.courseMissing(view.lessons.length - view.summarised),
            actionLabel: l.courseSummariseThem,
            onAction: () =>
                summariseLessons(context, ref, source, view, missing),
          ),
          const SizedBox(height: MTSpace.md),
        ],
        for (final e in courseIndex(view.lessons)) ...[
          _Entry(
            entry: e,
            onPoint: (at) => playLesson(context, ref, view, e.number, at),
            onSummarise: switch (view.items[e.number - 1]) {
              final item? => () => summariseLessons(
                context,
                ref,
                source,
                view,
                [item],
              ),
              null => null,
            },
          ),
          Divider(height: MTSpace.lg, color: p.line),
        ],
        Text(
          l.courseIndexNoteComputer,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.entry,
    required this.onPoint,
    required this.onSummarise,
  });

  final CourseEntry entry;
  final void Function(Duration at) onPoint;

  /// Null for a lesson whose clip is gone from the library.
  final VoidCallback? onSummarise;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final lesson = entry.lesson;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CourseNumber(number: entry.number),
        const SizedBox(width: MTSpace.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: lesson.title,
                      style: text.titleSmall?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (lesson.duration case final d?)
                      TextSpan(
                        text: '  ${askClock(d.inSeconds)}',
                        style: text.labelSmall?.copyWith(color: p.ink3),
                      ),
                  ],
                ),
                textDirection: mtTextDirectionOf(
                  lesson.title,
                  Directionality.of(context),
                ),
              ),
              const SizedBox(height: MTSpace.xxs),
              Text(
                entry.covers ?? l.courseNoSummary,
                style: text.bodyMedium?.copyWith(
                  color: entry.summarised ? p.ink2 : p.ink3,
                ),
              ),
              if (entry.points.isNotEmpty) ...[
                const SizedBox(height: MTSpace.xs),
                Wrap(
                  spacing: MTSpace.sm,
                  runSpacing: MTSpace.xs,
                  children: [
                    for (final point in entry.points)
                      CourseMoment(
                        label: askClock(point.at.inSeconds),
                        text: point.text,
                        onTap: () => onPoint(point.at),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (!entry.summarised && onSummarise != null)
          MTLinkButton(label: l.courseSummariseOne, onPressed: onSummarise),
      ],
    );
  }
}

/// A lesson's number, in a small round badge.
class CourseNumber extends StatelessWidget {
  const CourseNumber({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Container(
      width: MTSpace.xxl,
      height: MTSpace.xxl,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: p.line),
      ),
      child: Text(
        westernDigits('$number'),
        style: text.labelSmall?.copyWith(color: p.ink2),
      ),
    );
  }
}

/// A moment in a lesson: its time in a chip, what is said there beside
/// it, the whole a button that plays from there.
class CourseMoment extends StatelessWidget {
  const CourseMoment({
    super.key,
    required this.label,
    required this.onTap,
    this.text,
  });

  final String label;
  final String? text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final theme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MTRadius.badge),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: MTSpace.xs,
                vertical: 1,
              ),
              decoration: BoxDecoration(
                color: p.cardAlt,
                borderRadius: BorderRadius.circular(MTRadius.badge),
                border: Border.all(color: p.line),
              ),
              child: Text(
                label,
                textDirection: TextDirection.ltr,
                style: theme.labelSmall?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (text case final t?) ...[
              const SizedBox(width: MTSpace.xxs),
              Flexible(
                child: Text(
                  t,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.labelSmall?.copyWith(color: p.ink2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A course none of whose lessons has a summary yet: why the page is
/// empty, and the batch that fills it.
class CourseNone extends ConsumerWidget {
  const CourseNone({super.key, required this.view, required this.source});

  final CourseView view;
  final CourseSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final clips = view.unsummarised;
    return MTEmptyFrame(
      title: l.courseNoneTitle,
      message: l.courseNoneBody,
      actionLabel: clips.isEmpty ? null : l.courseSummariseAll,
      onAction: clips.isEmpty
          ? null
          : () => summariseLessons(context, ref, source, view, clips),
    );
  }
}
