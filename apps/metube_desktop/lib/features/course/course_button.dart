import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/card_data.dart';
import '../../data/ai/course_data.dart';
import '../../router.dart';
import '../../shell/pill.dart';
import '../../shell/player_controls.dart';

/// "Course summary" on a list's page (a pill) or in a folder's heading (a
/// glyph). Shown once there is something to make it from: a provider to
/// summarise with, or a lesson already summarised; never to someone who
/// never asked for AI.
class CourseButton extends ConsumerWidget {
  const CourseButton({
    super.key,
    required this.source,
    required this.urls,
    this.pill = false,
  });

  final CourseSource source;

  /// The course's clips, by address.
  final List<String> urls;

  final bool pill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardUrlsProvider).valueOrNull ?? const {};
    final shown =
        urls.isNotEmpty &&
        (ref.watch(cardProviderProvider) != null || urls.any(cards.contains));
    if (!shown) return const SizedBox.shrink();
    final l = context.mtl;
    void open() =>
        GoRouter.of(context).go(EmberRoutes.course(courseIdOf(source)));
    return pill
        ? EmberPill(
            label: l.courseTitle,
            icon: MTIcons.summary,
            selected: false,
            onTap: open,
          )
        : EmberPlayerControl(
            icon: MTIcons.summary,
            label: l.courseTitle,
            onTap: open,
          );
  }
}
