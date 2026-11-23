import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/screen/screen_data.dart';
import '../../shell/pill.dart';
import '../stats/stats_page.dart' show westernDigits;

/// A clip's two texts side by side in the transcript tab: what was said
/// and what was shown. The switch shows whenever the screen was read, so
/// a clip whose speech is not written down yet still offers that. What
/// was said comes first, since it is what the tab is for, unless there is
/// nothing of it to show yet ([shownFirst]).
class SaidOrShown extends StatefulWidget {
  const SaidOrShown({
    super.key,
    required this.said,
    required this.shown,
    this.shownFirst = false,
  });

  final Widget said;
  final Widget shown;
  final bool shownFirst;

  @override
  State<SaidOrShown> createState() => _SaidOrShownState();
}

class _SaidOrShownState extends State<SaidOrShown> {
  late var _shown = widget.shownFirst;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: MTSpace.xs,
          children: [
            EmberPill(
              label: l.desktopScreenSaid,
              selected: !_shown,
              onTap: () => setState(() => _shown = false),
            ),
            EmberPill(
              label: l.desktopScreenShown,
              selected: _shown,
              onTap: () => setState(() => _shown = true),
            ),
          ],
        ),
        const SizedBox(height: MTSpace.sm),
        Expanded(child: _shown ? widget.shown : widget.said),
      ],
    );
  }
}

/// Screen lines as the tab's lines: each from its second until the next
/// one, so the line on screen lights as the clip plays and a click plays
/// from there.
List<TranscriptSegment> screenSegments(ScreenText text) => [
  for (final (i, line) in text.lines.indexed)
    TranscriptSegment(
      start: line.at,
      end: i + 1 < text.lines.length
          ? text.lines[i + 1].at
          : line.at + const Duration(seconds: 3),
      text: line.text,
    ),
];

/// The line under screen text: where it was read, and when.
String screenSourceLine(BuildContext context, ScreenText text) {
  final local = text.readAt.toLocal();
  final loc = MaterialLocalizations.of(context);
  final day = local.year == DateTime.now().year
      ? loc.formatShortMonthDay(local)
      : loc.formatShortDate(local);
  return context.mtl.desktopScreenSourceLine(westernDigits(day));
}

/// Under a clip's screen text: deletes it, asking first, since reading it
/// took minutes and is not undone.
class ScreenDeleteLink extends ConsumerWidget {
  const ScreenDeleteLink({super.key, required this.canonicalUrl});

  final String canonicalUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    return MTLinkButton(
      label: l.desktopScreenDelete,
      icon: MTIcons.trash,
      danger: true,
      onPressed: () => unawaited(() async {
        final yes = await showMTConfirm(
          context,
          title: l.desktopScreenDeleteTitle,
          message: l.desktopScreenDeleteMessage,
          confirmLabel: l.delete,
          cancelLabel: l.cancel,
          destructive: true,
        );
        if (yes) await removeScreenText(ref, canonicalUrl);
      }()),
    );
  }
}
