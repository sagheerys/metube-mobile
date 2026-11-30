import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/course_data.dart';
import '../../data/ai/course_entry.dart';
import '../../router.dart';
import '../../shell/context_menu.dart';
import '../../shell/pill.dart';
import '../library/library_state.dart';
import '../stats/stats_page.dart' show westernDigits;
import 'course_export.dart';
import 'course_guide_view.dart';
import 'course_index_view.dart';

/// "Course summary" of a saved list or a folder: the index of its lessons
/// first, gathered from their summaries at no cost, then the three guides
/// written from them on request, and the export. Opened from the list's
/// page or the folder's heading, in that page's place.
class CoursePage extends ConsumerStatefulWidget {
  const CoursePage({super.key, required this.id});

  /// `list:<id>` or `folder:<path>`.
  final String id;

  @override
  ConsumerState<CoursePage> createState() => _CoursePageState();
}

class _CoursePageState extends ConsumerState<CoursePage> {
  /// Null is the index; otherwise the guide shown.
  CourseTemplate? _tab;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final source = courseSourceOf(widget.id);
    final asked = source == null ? null : ref.watch(courseViewProvider(source));
    final view = asked?.valueOrNull;
    if (source == null || (asked != null && !asked.isLoading && view == null)) {
      return Center(
        child: MTEmptyFrame(
          title: l.courseTitle,
          message: l.noPlaylistsMessage,
          actionLabel: l.navPlaylists,
          onAction: () => context.go(EmberRoutes.playlists),
        ),
      );
    }
    if (view == null) return const Center(child: MTSpinner());
    // Every guide is read once and kept while the page is open, with the
    // writing of each: a tab is then shown at once, never "not written
    // yet" for a moment while its file is read, and moving to another tab
    // does not stop a guide being written.
    for (final t in CourseTemplate.values) {
      ref.watch(courseGuideProvider((view.key, t)));
      ref.watch(courseWritingProvider((view.key, t)));
    }
    final length = view.length;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MTSpace.xl),
      child: MTReadableWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EmberPill(
              label: source.listId != null
                  ? l.courseBackList(mtName(view.name))
                  : l.courseBackFolder(mtName(view.name)),
              icon: MTIcons.back,
              mirrored: true,
              selected: false,
              onTap: () => _back(source),
            ),
            const SizedBox(height: MTSpace.md),
            // A wrap, not a row: at a large text size the link goes under
            // the title rather than past the window's edge.
            Wrap(
              spacing: MTSpace.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l.courseTitle, style: text.headlineSmall),
                MTLinkButton(
                  label: l.courseNotACourse,
                  onPressed: () => unawaited(_hide(source, view)),
                ),
              ],
            ),
            const SizedBox(height: MTSpace.xxs),
            Text(
              mtMetaLine([
                l.courseLessons(view.lessons.length),
                l.courseSummarisedCount(view.summarised),
                if (length.inMinutes >= 60)
                  l.courseAboutHours((length.inMinutes / 60).round())
                else if (length > Duration.zero)
                  l.courseAboutMinutes(length.inMinutes.clamp(1, 59)),
              ]),
              style: text.bodySmall?.copyWith(color: p.ink3),
            ),
            const SizedBox(height: MTSpace.md),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: MTSpace.sm,
                    runSpacing: MTSpace.sm,
                    children: [
                      for (final (tab, label) in [
                        (null, l.courseIndex),
                        (CourseTemplate.studyGuide, l.courseStudyGuide),
                        (CourseTemplate.faq, l.courseFaq),
                        (CourseTemplate.brief, l.courseBrief),
                        (CourseTemplate.cards, l.courseCards),
                      ])
                        EmberPill(
                          label: label,
                          selected: _tab == tab,
                          onTap: () => setState(() => _tab = tab),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: MTSpace.sm),
                Builder(
                  builder: (context) => EmberPill(
                    label: l.desktopExport,
                    icon: MTIcons.upload,
                    opensMenu: true,
                    selected: false,
                    onTap: () => unawaited(_export(context, view)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: MTSpace.lg),
            if (view.summarised == 0)
              CourseNone(view: view, source: source)
            else if (_tab case final template?)
              CourseGuideView(view: view, template: template)
            else
              CourseIndexView(view: view, source: source),
          ],
        ),
      ),
    );
  }

  /// Hides the entry for good (the user's word wins over the guess), then
  /// goes back to where it was.
  Future<void> _hide(CourseSource source, CourseView view) async {
    await ref.read(courseShownChoiceProvider(view.key).notifier).set(false);
    if (mounted) _back(source);
  }

  /// Back to the list, or to the library with the folder open.
  void _back(CourseSource source) {
    if (source.listId case final id?) {
      context.go(EmberRoutes.playlist(id));
      return;
    }
    ref.read(libraryViewProvider.notifier).setFolder(source.folder);
    context.go(EmberRoutes.library);
  }

  /// "Export": the tab shown as text or a document, or the review cards
  /// for Anki once they are written.
  Future<void> _export(BuildContext context, CourseView view) async {
    final l = context.mtl;
    final box = context.findRenderObject()! as RenderBox;
    final at = box.localToGlobal(box.size.bottomLeft(Offset.zero));
    final cards = await ref.read(
      courseGuideProvider((view.key, CourseTemplate.cards)).future,
    );
    if (!context.mounted) return;
    final chosen = await showEmberMenu<CourseExport>(context, at, [
      EmberMenuEntry(
        CourseExport.markdown,
        MTIcons.upload,
        l.desktopExportMarkdown,
        note: l.courseExportMarkdownHint,
      ),
      EmberMenuEntry(
        CourseExport.pdf,
        MTIcons.upload,
        l.desktopExportPdf,
        note: l.courseExportPdfHint,
      ),
      EmberMenuEntry(
        CourseExport.anki,
        MTIcons.upload,
        l.courseExportAnki,
        note: l.courseExportAnkiHint,
        enabled: cards != null,
      ),
    ]);
    if (chosen == null || !context.mounted) return;
    await exportCourse(context, ref, view, _tab, chosen);
  }
}

/// [tokens] in thousands, rounded up, for a cost line.
String courseThousands(int tokens) =>
    westernDigits('${(tokens / 1000).ceil().clamp(1, 999)}');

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
