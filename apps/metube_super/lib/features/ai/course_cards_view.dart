import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'ask_answer_view.dart' show askClock;
import 'course_data.dart';
import 'course_parts.dart';

/// The review cards: how many, then each question with its answer hidden
/// until asked for, the answer playing its lesson from its moment.
class CourseCardsList extends StatefulWidget {
  const CourseCardsList({super.key, required this.view, required this.cards});

  final CourseView view;
  final CourseGuide cards;

  @override
  State<CourseCardsList> createState() => _CourseCardsListState();
}

class _CourseCardsListState extends State<CourseCardsList> {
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
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (_shown.contains(i)) ...[
            const SizedBox(height: MTSpace.xxs),
            Text(card.text, style: text.bodyMedium),
            Wrap(
              spacing: MTSpace.sm,
              children: [
                for (final c in card.cites)
                  CourseMoment(
                    label: l.courseCite(
                      mtWesternDigits('${c.lesson}'),
                      askClock(c.at.inSeconds),
                    ),
                    onTap: () => unawaited(
                      playLesson(context, widget.view, c.lesson, c.at),
                    ),
                  ),
              ],
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(
                () => _shown.contains(i) ? _shown.remove(i) : _shown.add(i),
              ),
              child: Text(
                _shown.contains(i) ? l.courseHideAnswer : l.courseShowAnswer,
              ),
            ),
          ),
          Divider(height: MTSpace.lg, color: p.line),
        ],
      ],
    );
  }
}
