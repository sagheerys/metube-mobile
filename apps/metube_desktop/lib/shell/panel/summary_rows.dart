import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'summary_states.dart';

/// A moment and what happens at it; the moment is a button that plays the
/// clip from there.
class SummaryMoment extends StatelessWidget {
  const SummaryMoment({
    super.key,
    required this.at,
    required this.player,
    required this.child,
  });

  final Duration at;
  final MTPlayer player;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StampButton(at: at, player: player),
        const SizedBox(width: MTSpace.sm),
        Expanded(child: child),
      ],
    ),
  );
}

/// A moment in the clip as a small bordered chip; a click plays from it.
class StampButton extends StatelessWidget {
  const StampButton({super.key, required this.at, required this.player});

  final Duration at;
  final MTPlayer player;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final stamp = mtFormatDuration(at);
    final corner = BorderRadius.circular(MTCorners.desktop.chip);
    return MTShortcutTooltip(
      message: context.mtl.aiSummaryJump(stamp),
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: corner,
          side: BorderSide(
            color: p.line2,
            width: MTThemeX.of(context).hairline,
          ),
        ),
        child: InkWell(
          borderRadius: corner,
          onTap: () => unawaited(player.seek(at)),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MTSpace.xs + 2,
              vertical: 1,
            ),
            child: Text(
              stamp,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelSmall?.tabular
                  .copyWith(color: p.ink2),
            ),
          ),
        ),
      ),
    );
  }
}

/// One thing the clip mentions: its name as said, its kind, the copy
/// button only for an address written in the text, and its moment.
class MentionRow extends StatelessWidget {
  const MentionRow({super.key, required this.mention, required this.player});

  final CardMention mention;
  final MTPlayer player;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final url = mention.url;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs / 2),
      child: Row(
        children: [
          // The name's side takes all the room left, so every moment sits
          // at the row's end: a Spacer beside a Flexible name would split
          // that room with it and leave the moments ragged.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    // Isolated: a Latin name in the Arabic panel keeps its
                    // letters in order and its place at the row's start.
                    mtName(mention.name),
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(width: MTSpace.sm),
                Text(
                  mentionKindName(l, mention.kind),
                  style: text.labelSmall?.copyWith(color: p.ink3),
                ),
                if (mention.evidence == MentionEvidence.screen) ...[
                  const SizedBox(width: MTSpace.xs),
                  // Gives way first at a large text size: the name and its
                  // kind come before where it was seen.
                  const Flexible(child: ShownMark()),
                ],
                if (url != null)
                  MTShortcutTooltip(
                    message: l.aiSummaryCopyAddress,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        unawaited(Clipboard.setData(ClipboardData(text: url)));
                        showMTNotice(
                          context,
                          message: l.aiSummaryAddressCopied,
                          icon: MTIcons.copy,
                        );
                      },
                      icon: MTIcon(
                        MTIcons.copy,
                        size: MTSpace.md,
                        color: p.ink3,
                        semanticLabel: l.aiSummaryCopyAddress,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (mention.at case final at?) StampButton(at: at, player: player),
        ],
      ),
    );
  }
}

String mentionKindName(MTLocalizations l, MentionKind kind) => switch (kind) {
  MentionKind.service => l.aiMentionService,
  MentionKind.tool => l.aiMentionTool,
  MentionKind.program => l.aiMentionProgram,
  MentionKind.system => l.aiMentionSystem,
  MentionKind.repository => l.aiMentionRepository,
  MentionKind.book => l.aiMentionBook,
  MentionKind.website => l.aiMentionWebsite,
  MentionKind.person => l.aiMentionPerson,
  MentionKind.other => l.aiMentionOther,
};

/// Beside a name the screen showed and no one said: where to look for it.
class ShownMark extends StatelessWidget {
  const ShownMark({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MTSpace.xs + 2),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(MTCorners.desktop.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MTIcon(MTIcons.screenText, size: MTSpace.md - 2, color: p.ink2),
          const SizedBox(width: MTSpace.xs / 2),
          Flexible(
            child: Text(
              context.mtl.aiMentionOnScreen,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: p.ink2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Which text a card was made from, for its foot; null for an
/// assistant's card of a clip with no text here, where it is not known.
String? summaryFrom(MTLocalizations l, CardBasis basis, String language) {
  final said = switch (basis.source) {
    CardBasis.fromAssistant => null,
    CardBasis.fromScreen => null,
    Transcript.speech => l.aiSummaryFromSpeech(language),
    Transcript.translation ||
    Transcript.assistant => l.aiSummaryFromTranslation(language),
    _ => l.aiSummaryFromCaptions(language),
  };
  if (basis.source == CardBasis.fromScreen) return l.aiSummaryFromScreen;
  if (said == null) return null;
  return basis.screen ? l.aiSummaryWithScreen(said) : said;
}

/// Above a card made from speech alone, once the screen was read: a quiet
/// line, not a warning, and the way to a card of both.
class ScreenAfterNote extends StatelessWidget {
  const ScreenAfterNote({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    return Container(
      margin: const EdgeInsets.only(bottom: MTSpace.md),
      padding: const EdgeInsets.fromLTRB(
        MTSpace.md,
        MTSpace.sm,
        MTSpace.md,
        MTSpace.xs,
      ),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(MTCorners.desktop.chip),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.aiSummaryScreenAfter,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: p.ink2, height: 1.6),
          ),
          SummaryLink(
            label: l.aiSummaryScreenAfterAction,
            icon: MTIcons.screenText,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}
