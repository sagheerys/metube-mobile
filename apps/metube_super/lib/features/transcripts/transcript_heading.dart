import 'package:flutter/material.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'source_sheet.dart';

/// The top of a transcript: its title, the match count with arrows to
/// step between matches, the languages, and a search field that stays
/// folded away until asked for.
///
/// **One search on screen at a time** (field report 2026-09-30): opened
/// from the library's results, a second field repeating the library's own
/// words sat right under it and read as two searches. The words searched
/// for now show as a count with arrows; a field appears only on request.
class TranscriptHeading extends StatelessWidget {
  const TranscriptHeading({
    super.key,
    required this.title,
    required this.transcripts,
    required this.shown,
    required this.query,
    required this.matchCount,
    required this.searching,
    required this.field,
    required this.onSearchToggle,
    required this.onQueryChanged,
    required this.onStep,
    required this.onShow,
    this.onSource,
    this.onClose,
    this.onRead,
    this.languageAction,
    this.languageNote,
  });

  final String title;
  final List<Transcript> transcripts;
  final Transcript shown;
  final String query;
  final int matchCount;
  final bool searching;
  final TextEditingController field;
  final VoidCallback onSearchToggle;
  final VoidCallback onQueryChanged;

  /// Moves to the next match (1) or the one before (-1).
  final void Function(int step) onStep;
  final void Function(Transcript transcript) onShow;

  /// Another source of the shown language was picked: it takes that
  /// language's place. Null hides the source button.
  final void Function(Transcript transcript)? onSource;

  /// Shown as a close button when the transcript sits in a panel rather
  /// than a sheet, which has no edge to drag down.
  final VoidCallback? onClose;

  /// Opens the text as an article, to read rather than follow.
  final VoidCallback? onRead;

  /// At the end of the languages' row: "+ Translate". With it the row
  /// shows for a clip of one language too.
  final Widget? languageAction;

  /// Under the languages: a translation under way.
  final Widget? languageNote;

  @override
  Widget build(BuildContext context) {
    final l10n = context.mtl;
    final text = Theme.of(context).textTheme;
    final p = MTThemeX.of(context).palette;
    final (titleDirection, titleAlign) = mtForeignLine(context, title);
    final hasQuery = query.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                textDirection: titleDirection,
                textAlign: titleAlign,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium,
              ),
            ),
            if (onRead case final read?)
              TextButton.icon(
                onPressed: read,
                style: TextButton.styleFrom(
                  foregroundColor: p.ink2,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const MTIcon(MTIcons.reading, size: 18),
                label: Text(l10n.readingRead),
              ),
            IconButton(
              onPressed: onSearchToggle,
              tooltip: l10n.transcriptFind,
              isSelected: searching,
              icon: MTIcon(MTIcons.search, color: p.ink2),
              selectedIcon: MTIcon(MTIcons.close, color: p.accent),
            ),
            if (onClose case final close?)
              IconButton(
                onPressed: close,
                tooltip: l10n.dismiss,
                icon: MTIcon(MTIcons.close, color: p.ink2),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                mtMetaLine([
                  l10n.transcriptFull,
                  if (hasQuery) l10n.transcriptMatches(matchCount),
                ]),
                style: text.bodySmall!.copyWith(color: p.ink3),
              ),
            ),
            if (onSource case final picked?)
              // Yields to the line beside it at large text on a narrow
              // phone, its name cut short rather than spilling out.
              Flexible(
                child: SourceButton(shown: shown, onPicked: picked),
              ),
            if (hasQuery && matchCount > 0) ...[
              IconButton(
                onPressed: () => onStep(-1),
                tooltip: l10n.transcriptPreviousMatch,
                visualDensity: VisualDensity.compact,
                icon: MTIcon(MTIcons.chevronUp, color: p.accent),
              ),
              IconButton(
                onPressed: () => onStep(1),
                tooltip: l10n.transcriptNextMatch,
                visualDensity: VisualDensity.compact,
                icon: MTIcon(MTIcons.chevronDown, color: p.accent),
              ),
            ],
          ],
        ),
        if (searching) ...[
          const SizedBox(height: MTSpace.xs),
          MTSearchField(
            hint: l10n.transcriptFind,
            controller: field,
            autofocus: true,
            onChanged: (_) => onQueryChanged(),
          ),
        ],
        if (transcripts.length > 1 || languageAction != null) ...[
          const SizedBox(height: MTSpace.sm),
          Row(
            children: [
              // Scrolled sideways rather than squeezed: a clip with six
              // languages left each about sixty points, and every name read
              // "En…".
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<Transcript>(
                    showSelectedIcon: false,
                    segments: [
                      for (final t in transcripts)
                        ButtonSegment(
                          value: t,
                          // A machine translation says so where it is chosen.
                          label: Text(
                            Transcript.translated(t.source)
                                ? mtMetaLine([
                                    mtSpokenLanguageName(t.language),
                                    t.source == Transcript.assistant
                                        ? l10n.transcriptsManageAssistant
                                        : l10n.translateMachine,
                                  ])
                                : mtLanguageName(t.language),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    selected: {shown},
                    onSelectionChanged: (choice) => onShow(choice.first),
                  ),
                ),
              ),
              ?languageAction,
            ],
          ),
        ],
        ?languageNote,
      ],
    );
  }
}
