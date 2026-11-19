import 'package:flutter/material.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../shell/pill.dart';
import '../stats/stats_page.dart' show westernDigits;

/// A clip's two texts side by side in the transcript tab: what was said
/// and what was shown. The switch shows only when both exist, and what was
/// said comes first, since it is what the tab is for.
class SaidOrShown extends StatefulWidget {
  const SaidOrShown({super.key, required this.said, required this.shown});

  final Widget said;
  final Widget shown;

  @override
  State<SaidOrShown> createState() => _SaidOrShownState();
}

class _SaidOrShownState extends State<SaidOrShown> {
  var _shown = false;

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
