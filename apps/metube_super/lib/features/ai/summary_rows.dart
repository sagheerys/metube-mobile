import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

/// A moment and what happens at it; the moment is a button that plays the
/// clip from there.
class SummaryMoment extends StatelessWidget {
  const SummaryMoment({
    super.key,
    required this.at,
    required this.onMoment,
    required this.child,
  });

  final Duration at;
  final void Function(Duration at) onMoment;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StampButton(at: at, onMoment: onMoment),
        const SizedBox(width: MTSpace.sm),
        Expanded(child: child),
      ],
    ),
  );
}

/// A moment in the clip as a small bordered chip; a tap plays from it.
class StampButton extends StatelessWidget {
  const StampButton({super.key, required this.at, required this.onMoment});

  final Duration at;
  final void Function(Duration at) onMoment;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final stamp = mtFormatDuration(at);
    final corner = BorderRadius.circular(MTRadius.chip);
    return Semantics(
      button: true,
      label: context.mtl.aiSummaryJump(stamp),
      excludeSemantics: true,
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
          onTap: () => onMoment(at),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MTSpace.sm,
              vertical: MTSpace.xxs,
            ),
            child: Text(
              stamp,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelMedium?.tabular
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
  const MentionRow({super.key, required this.mention, required this.onMoment});

  final CardMention mention;
  final void Function(Duration at) onMoment;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final url = mention.url;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xxs),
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
                    // Isolated: a Latin name in an Arabic sheet keeps its
                    // letters in order and its place at the row's start.
                    mtName(mention.name),
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(width: MTSpace.sm),
                Text(
                  mentionKindName(l, mention.kind),
                  style: text.labelMedium?.copyWith(color: p.ink3),
                ),
                if (mention.evidence == MentionEvidence.screen) ...[
                  const SizedBox(width: MTSpace.xs),
                  // Gives way first at a large text size: the name and its
                  // kind come before where it was seen.
                  const Flexible(child: ShownMark()),
                ],
                if (url != null)
                  IconButton(
                    tooltip: l.aiSummaryCopyAddress,
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: url)));
                      showMTSnack(context, l.aiSummaryAddressCopied);
                    },
                    icon: MTIcon(
                      MTIcons.copy,
                      size: MTSpace.lg,
                      color: p.ink3,
                      semanticLabel: l.aiSummaryCopyAddress,
                    ),
                  ),
              ],
            ),
          ),
          if (mention.at case final at?)
            StampButton(at: at, onMoment: onMoment),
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

/// Beside a name the clip's screen showed and no one said: where to look
/// for it. Only the computer reads screens; the card says so here too.
class ShownMark extends StatelessWidget {
  const ShownMark({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MTSpace.xs + 2),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(MTRadius.chip),
      ),
      child: Text(
        context.mtl.aiMentionOnScreen,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: p.ink2),
      ),
    );
  }
}
