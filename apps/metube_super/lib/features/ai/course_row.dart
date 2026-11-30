import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import 'card_data.dart';
import 'course_entry.dart';
import 'course_screen.dart';

/// "Course summary" on a list's page, under its play buttons, with how
/// many lessons have a summary. Shown when the list looks like a course
/// rather than songs and there is something to make it from, or when the
/// user said to show it.
class CourseRow extends ConsumerWidget {
  const CourseRow({super.key, required this.listId, required this.urls});

  final String listId;

  /// The list's clips, by address.
  final List<String> urls;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!courseEntryShown(ref, listId)) return const SizedBox.shrink();
    final cards = ref.watch(cardUrlsProvider).valueOrNull ?? const {};
    final summarised = urls.where(cards.contains).length;
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.sm),
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MTRadius.card),
          side: BorderSide(color: p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: MTIcon(MTIcons.summary, color: p.ink2),
          title: Text(l.courseTitle),
          subtitle: Text(
            l.courseRowHint(
              mtWesternDigits('$summarised'),
              mtWesternDigits('${urls.length}'),
            ),
          ),
          trailing: MTIcon(
            MTIcons.forward,
            matchTextDirection: true,
            size: 18,
            color: p.ink3,
          ),
          // Over the whole app, as the reading page is.
          onTap: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(
              builder: (_) => CourseScreen(listId: listId),
            ),
          ),
        ),
      ),
    );
  }
}
