import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import 'package:mt_ai/mt_ai.dart' show courseKey;
import 'package:mt_media/library.dart';

import '../../data/ai/course_entry.dart';
import '../../data/ai/course_data.dart';
import '../../router.dart';
import '../../shell/pill.dart';
import '../../shell/player_controls.dart';

/// "Course summary" on a list's page (a pill) or in a folder's heading (a
/// glyph). Shown when the clips look like a course rather than songs and
/// there is something to make it from, or when the user said to show it;
/// never to someone who never asked for AI.
class CourseButton extends ConsumerWidget {
  const CourseButton({
    super.key,
    required this.source,
    required this.clips,
    this.pill = false,
  });

  final CourseSource source;
  final List<LibraryItem> clips;

  final bool pill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = courseKey(listId: source.listId, folder: source.folder);
    if (!courseEntryShown(ref, key, clips)) return const SizedBox.shrink();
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
