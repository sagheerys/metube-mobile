import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'summary_card.dart' show summaryFrom;
import 'summary_rows.dart';

/// Puts [card] on the clipboard as plain text, with the clip's [title] and
/// address on top and, last, who wrote it, when, and from which text.
void copySummary(
  BuildContext context, {
  required String title,
  required Artifact artifact,
  required ClipCard card,
}) {
  final l = context.mtl;
  final text = summaryCopyText(
    title: title,
    canonicalUrl: artifact.id.canonicalUrl,
    card: card,
    pointsHeading: l.aiSummaryPoints,
    mentionsHeading: l.aiSummaryMentions,
    kindName: (kind) => mentionKindName(l, kind),
    clock: mtFormatDuration,
    footer: summaryCopyFooter(context, artifact, card),
  );
  unawaited(Clipboard.setData(ClipboardData(text: text)));
  showMTSnack(context, l.aiSummaryCopied);
}

/// The copy's last lines. Unlike the card's foot, the line that says a
/// model wrote it stays on a card edited by hand, followed by the edit:
/// pasted elsewhere, the text no longer sits under the sheet that says so.
/// The date has its year, since the copy may be read years later.
List<String> summaryCopyFooter(
  BuildContext context,
  Artifact artifact,
  ClipCard card,
) {
  final l = context.mtl;
  final day = mtWesternDigits(
    MaterialLocalizations.of(context)
        .formatShortDate(artifact.createdAt.toLocal()),
  );
  final language = mtLanguageName(Transcript.baseLanguage(card.basis.language));
  final assistant = artifact.assistant;
  return [
    if (assistant != null)
      l.aiSummaryByAssistant(assistant, day)
    else
      l.aiSummaryMade(artifact.model, day),
    if (artifact.edited) l.aiSummaryEditedLine(day),
    ?summaryFrom(l, card.basis, language),
  ];
}
