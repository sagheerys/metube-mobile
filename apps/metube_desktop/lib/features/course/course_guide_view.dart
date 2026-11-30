import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/card_data.dart';
import '../../data/ai/course_data.dart';
import '../reading/ask_answer_view.dart' show askClock;
import '../reading/ask_failed.dart';
import '../stats/stats_page.dart' show westernDigits;
import 'course_index_view.dart';
import 'course_page.dart' show courseThousands;

/// The heading of [template] in the reader's language.
String courseTemplateName(MTLocalizations l, CourseTemplate template) =>
    switch (template) {
      CourseTemplate.studyGuide => l.courseStudyGuide,
      CourseTemplate.faq => l.courseFaq,
      CourseTemplate.brief => l.courseBrief,
      CourseTemplate.cards => l.courseCards,
    };

/// One of a course's guides: what writing it takes before the button,
/// then the guide with each part's lesson moments, the mark of what wrote
/// it, and a word when lessons changed since. Nothing is written unasked.
class CourseGuideView extends ConsumerWidget {
  const CourseGuideView({
    super.key,
    required this.view,
    required this.template,
  });

  final CourseView view;
  final CourseTemplate template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final of = (view.key, template);
    final writing = ref.watch(courseWritingProvider(of));
    final asked = ref.watch(courseGuideProvider(of));
    final made = asked.valueOrNull;
    final guide = made == null ? null : CourseGuide.fromJson(made.data);
    final talk = ref.read(courseWritingProvider(of).notifier);
    void write() => unawaited(talk.write(view));
    if (writing.busy) {
      return Row(
        children: [
          const MTSpinner(size: 18),
          const SizedBox(width: MTSpace.sm),
          Expanded(
            child: Text(
              l.courseWriting,
              style: text.bodyMedium?.copyWith(color: p.ink2),
            ),
          ),
          MTLinkButton(label: l.askStop, onPressed: talk.stop),
        ],
      );
    }
    if (writing.failure case final f?) {
      return AskFailed(question: '', failure: f, onRetry: write);
    }
    // Still being read: nothing yet, rather than "not written" for a moment.
    if (!asked.hasValue) return const SizedBox.shrink();
    if (made == null || guide == null) {
      return _NotYet(view: view, template: template, onWrite: write);
    }
    final day = westernDigits(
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
        if (template == CourseTemplate.cards)
          CourseCardsList(view: view, cards: guide)
        else
          for (final section in guide.sections) ...[
            if (section.title case final t?) ...[
              Text(
                t,
                textDirection: mtTextDirectionOf(t, Directionality.of(context)),
                style: text.titleMedium?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w700,
                ),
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
                          westernDigits('${c.lesson}'),
                          askClock(c.at.inSeconds),
                        ),
                        onTap: () =>
                            playLesson(context, ref, view, c.lesson, c.at),
                      ),
                    ),
                  ],
                ],
              ),
              textDirection: mtTextDirectionOf(
                section.text,
                Directionality.of(context),
              ),
              style: text.bodyMedium?.copyWith(color: p.ink, height: 1.7),
            ),
            const SizedBox(height: MTSpace.md),
          ],
        Divider(height: MTSpace.lg, color: p.line),
        Wrap(
          spacing: MTSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              mtMetaLine([
                l.aiSummaryMade(made.model, day),
                l.courseFromSummaries(guide.lessons.length),
              ]),
              style: text.labelSmall?.copyWith(color: p.ink3),
            ),
            MTLinkButton(
              label: l.courseRewrite,
              icon: MTIcons.refresh,
              onPressed: write,
            ),
          ],
        ),
      ],
    );
  }
}

/// A guide not written yet: what it is written from, what it costs and
/// with which model, and the button. Without a provider, how to get one.
class _NotYet extends ConsumerWidget {
  const _NotYet({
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
    final title = switch (template) {
      CourseTemplate.studyGuide => l.courseStudyNotYet,
      CourseTemplate.faq => l.courseFaqNotYet,
      CourseTemplate.brief => l.courseBriefNotYet,
      CourseTemplate.cards => l.courseCardsNotYet,
    };
    return Container(
      padding: const EdgeInsets.all(MTSpace.xl),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(MTRadius.card),
        border: Border.all(color: p.line),
      ),
      child: Column(
        children: [
          Text(
            title,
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

/// The review cards: how many, then each question with its answer hidden
/// until asked for, the answer playing its lesson from its moment.
class CourseCardsList extends ConsumerStatefulWidget {
  const CourseCardsList({super.key, required this.view, required this.cards});

  final CourseView view;
  final CourseGuide cards;

  @override
  ConsumerState<CourseCardsList> createState() => _CourseCardsListState();
}

class _CourseCardsListState extends ConsumerState<CourseCardsList> {
  final _shown = <int>{};

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final cards = widget.cards.sections;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.courseCardCount(cards.length),
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
        const SizedBox(height: MTSpace.sm),
        for (final (i, card) in cards.indexed) ...[
          Text(
            card.title ?? card.text,
            style: text.titleSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: MTSpace.xxs),
          if (_shown.contains(i)) ...[
            Text(card.text, style: text.bodyMedium?.copyWith(color: p.ink)),
            Wrap(
              spacing: MTSpace.sm,
              children: [
                for (final c in card.cites)
                  CourseMoment(
                    label: l.courseCite(
                      westernDigits('${c.lesson}'),
                      askClock(c.at.inSeconds),
                    ),
                    onTap: () =>
                        playLesson(context, ref, widget.view, c.lesson, c.at),
                  ),
              ],
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MTLinkButton(
              label: _shown.contains(i)
                  ? l.courseHideAnswer
                  : l.courseShowAnswer,
              onPressed: () => setState(
                () => _shown.contains(i) ? _shown.remove(i) : _shown.add(i),
              ),
            ),
          ),
          Divider(height: MTSpace.lg, color: p.line),
        ],
      ],
    );
  }
}
