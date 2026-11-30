import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../transcripts/transcript_moment.dart';
import '../transcripts/transcript_openers.dart';
import 'ask_answer_view.dart' show askClock;
import 'card_data.dart';
import 'course_data.dart';

/// The heading of [template] in the reader's language.
String courseTemplateName(MTLocalizations l, CourseTemplate template) =>
    switch (template) {
      CourseTemplate.studyGuide => l.courseStudyGuide,
      CourseTemplate.faq => l.courseFaq,
      CourseTemplate.brief => l.courseBrief,
      CourseTemplate.cards => l.courseCards,
    };

/// [tokens] in thousands, rounded up, for a cost line.
String courseThousands(int tokens) =>
    mtWesternDigits('${(tokens / 1000).ceil().clamp(1, 999)}');

/// Plays [view]'s lesson [number] from [at], the course page closing
/// first so the player is what the user returns to.
Future<void> playLesson(
  BuildContext context,
  CourseView view,
  int number,
  Duration at,
) async {
  if (number < 1 || number > view.items.length) return;
  final item = view.items[number - 1];
  if (item == null) return;
  final read = ProviderScope.containerOf(context, listen: false).read;
  Navigator.of(context).pop();
  await playFromMoment(context, read, item, at);
}

/// The course index: each lesson with what it covers and its key moments.
/// A lesson without a summary opens its own page on the summary tab.
class CourseIndexList extends StatelessWidget {
  const CourseIndexList({super.key, required this.view});

  final CourseView view;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final missing = view.lessons.length - view.summarised;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (missing > 0) ...[
          MTWarningBox(
            message: '${l.courseMissing(missing)} ${l.courseMissingWhere}',
          ),
          const SizedBox(height: MTSpace.md),
        ],
        for (final e in courseIndex(view.lessons)) ...[
          _Entry(
            entry: e,
            onPoint: (at) => unawaited(playLesson(context, view, e.number, at)),
            onOpen: switch (view.items[e.number - 1]) {
              final item? when !e.summarised => () => showTranscriptSheet(
                context,
                item,
                '',
                summaryFirst: true,
              ),
              _ => null,
            },
          ),
          Divider(height: MTSpace.lg, color: p.line),
        ],
        Text(
          l.courseIndexNotePhone,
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
    required this.onOpen,
  });

  final CourseEntry entry;
  final void Function(Duration at) onPoint;

  /// For a lesson with no summary: its page, on the summary tab.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final lesson = entry.lesson;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${mtWesternDigits('${entry.number}')}. ${lesson.title}',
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
    );
    return onOpen == null ? body : InkWell(onTap: onOpen, child: body);
  }
}

/// A moment in a lesson: its time in a chip and what is said there, the
/// whole a button that plays from there.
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
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: MTSpace.xxs),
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
      ),
    );
  }
}

/// A guide not written yet: what it is written from, what it costs and
/// with which model, and the button. Without a provider, how to get one.
class CourseNotYet extends ConsumerWidget {
  const CourseNotYet({
    super.key,
    required this.view,
    required this.template,
    required this.onWrite,
  });

  final CourseView view;
  final CourseTemplate template;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final model = ref.watch(cardProviderProvider)?.model;
    final est = estimateCourse(
      template,
      view.sendable,
      language: languageName(ref.watch(cardLanguageProvider)),
    );
    return Container(
      padding: const EdgeInsets.all(MTSpace.xl),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(MTRadius.card),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            switch (template) {
              CourseTemplate.studyGuide => l.courseStudyNotYet,
              CourseTemplate.faq => l.courseFaqNotYet,
              CourseTemplate.brief => l.courseBriefNotYet,
              CourseTemplate.cards => l.courseCardsNotYet,
            },
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: MTSpace.xs),
          Text(
            [
              l.courseWrittenFrom(view.summarised),
              if (model != null)
                l.courseCostWith(
                  courseThousands(est.input + est.output),
                  mtName(model),
                ),
              if (view.private.isNotEmpty)
                l.coursePrivateLeftOut(view.private.length),
            ].join(' '),
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: p.ink2),
          ),
          const SizedBox(height: MTSpace.md),
          if (model == null)
            Text(
              l.courseNeedsProvider,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: p.ink3),
            )
          else
            FilledButton(onPressed: onWrite, child: Text(l.courseWrite)),
        ],
      ),
    );
  }
}
