import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'card_data.dart';
import 'summary_copy.dart';
import 'summary_length.dart';
import 'summary_rows.dart';
import 'summary_states.dart';

/// A clip's card, in the order Ember shows it: the paragraph, the key
/// points with their moments, what the clip mentions, and where the
/// summary came from. Shown as plain text: nothing the model wrote opens
/// or runs, and an address is copied, never followed.
class SummaryCard extends ConsumerWidget {
  const SummaryCard({
    super.key,
    required this.title,
    required this.artifact,
    required this.card,
    required this.onMoment,
    required this.stale,
    required this.onRegenerate,
    required this.onEdit,
    required this.onDelete,
    this.controller,
  });

  /// The clip's title, at the head of a copied summary.
  final String title;
  final Artifact artifact;
  final ClipCard card;
  final void Function(Duration at) onMoment;

  /// The text it was made from has changed since.
  final bool stale;
  final VoidCallback onRegenerate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// The sheet's own, so dragging the list drags the sheet as the
  /// transcript does.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    // An assistant's card was not asked with a length or instructions.
    final asked = artifact.assistant == null;
    final length = card.basis.length ?? CardLength.medium;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final ambient = Directionality.of(context);
    Widget heading(String title) => Padding(
      padding: const EdgeInsets.only(top: MTSpace.lg, bottom: MTSpace.xs),
      child: Text(title, style: text.titleSmall?.copyWith(color: p.ink2)),
    );
    return ListView(
      controller: controller,
      padding: const EdgeInsets.only(bottom: MTSpace.lg),
      children: [
        if (artifact.edited)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Mark(label: l.aiSummaryEditedMark, icon: MTIcons.edit),
          )
        // Saved by an assistant linked to the computer, reaching this phone
        // with the rest of the library.
        else if (artifact.assistant != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Mark(label: l.aiSummaryAssistantMark, icon: MTIcons.link),
          ),
        if (stale) ...[
          Text(l.aiSummaryStale, style: text.bodySmall?.copyWith(color: p.err)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SummaryLink(
              label: l.aiSummaryStaleAction,
              onTap: onRegenerate,
            ),
          ),
          const SizedBox(height: MTSpace.sm),
        ],
        Text(
          card.summary,
          textDirection: mtTextDirectionOf(card.summary, ambient),
          style: text.bodyLarge?.copyWith(height: 1.8),
        ),
        if (card.points.isNotEmpty) ...[
          heading(l.aiSummaryPoints),
          for (final point in card.points)
            SummaryMoment(
              at: point.at,
              onMoment: onMoment,
              child: Text(
                point.text,
                textDirection: mtTextDirectionOf(point.text, ambient),
                style: text.bodyMedium?.copyWith(color: p.ink, height: 1.6),
              ),
            ),
        ],
        if (card.mentions.isNotEmpty) ...[
          heading(l.aiSummaryMentions),
          for (final m in card.mentions)
            MentionRow(mention: m, onMoment: onMoment),
        ],
        const SizedBox(height: MTSpace.lg),
        Divider(height: 1, thickness: MTThemeX.of(context).hairline),
        const SizedBox(height: MTSpace.md),
        _Source(artifact: artifact, card: card),
        const SizedBox(height: MTSpace.sm),
        Wrap(
          spacing: MTSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SummaryLink(
              label: l.aiSummaryRegenerate,
              icon: MTIcons.refresh,
              dim: artifact.edited,
              onTap: onRegenerate,
            ),
            if (asked)
              SummaryLink(
                label: l.aiSummaryLengthAt(cardLengthName(l, length)),
                onTap: () => unawaited(_length(context, ref, length)),
              ),
            SummaryLink(
              label: l.aiSummaryEdit,
              icon: MTIcons.edit,
              onTap: onEdit,
            ),
            SummaryLink(
              label: l.aiSummaryCopy,
              icon: MTIcons.copy,
              onTap: () => copySummary(
                context,
                title: title,
                artifact: artifact,
                card: card,
              ),
            ),
            if (asked)
              SummaryLink(
                label: l.aiSummaryShowInstructions,
                dim: true,
                onTap: () => unawaited(
                  showCardInstructions(
                    context,
                    cardInstructionsUsed(card, language: artifact.id.language),
                  ),
                ),
              ),
            SummaryLink(
              label: l.delete,
              icon: MTIcons.trash,
              dim: true,
              onTap: onDelete,
            ),
          ],
        ),
      ],
    );
  }

  /// Another length: kept for the summaries to come, and this one made
  /// again at it (asking first over a card edited by hand).
  Future<void> _length(
    BuildContext context,
    WidgetRef ref,
    CardLength current,
  ) async {
    final chosen = await pickCardLength(
      context,
      current,
      note: context.mtl.aiSummaryLengthNote,
    );
    if (chosen == null || chosen == current) return;
    await ref.read(summaryWishesProvider.notifier).setLength(chosen);
    onRegenerate();
  }
}

/// The card's foot: who wrote it and from which text. Always there, so a
/// summary is never taken for the clip's own words.
class _Source extends StatelessWidget {
  const _Source({required this.artifact, required this.card});

  final Artifact artifact;
  final ClipCard card;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    // Western digits, as in the moments beside it and the rest of the app:
    // the Arabic date format would mix two numeral systems in one line.
    final day = mtWesternDigits(
      MaterialLocalizations.of(context)
          .formatShortMonthDay(artifact.createdAt.toLocal()),
    );
    final language = mtLanguageName(
      Transcript.baseLanguage(card.basis.language),
    );
    final assistant = artifact.assistant;
    final lines = artifact.edited
        ? [l.aiSummaryEditedLine(day), l.aiSummaryEditedKeep]
        : [
            if (assistant != null)
              l.aiSummaryByAssistant(mtName(assistant), day)
            else
              l.aiSummaryMade(mtName(artifact.model), day),
            // An assistant's summary of a clip with no text names no text:
            // what it read is not known.
            ?summaryFrom(l, card.basis, language),
          ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: MTSpace.xxs / 2),
          child: MTIcon(MTIcons.summary, size: MTSpace.lg, color: p.ink3),
        ),
        const SizedBox(width: MTSpace.sm),
        Expanded(
          child: Text(
            lines.join('\n'),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: p.ink3, height: 1.7),
          ),
        ),
      ],
    );
  }
}

/// A small label at the head of the card, for one not made by the
/// provider as it stands: edited by hand.
class _Mark extends StatelessWidget {
  const _Mark({required this.label, required this.icon});

  final String label;
  final MTIconData icon;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Container(
      margin: const EdgeInsets.only(bottom: MTSpace.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: MTSpace.sm,
        vertical: MTSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(MTRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MTIcon(icon, size: MTSpace.md, color: p.ink2),
          const SizedBox(width: MTSpace.xs),
          // At the largest text a phone allows, a label can pass the width.
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: p.ink2, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Which text a card was made from, for its foot; null for an
/// assistant's card of a clip with no text, where it is not known. A card
/// from the computer may have had the clip's screen text with it.
String? summaryFrom(MTLocalizations l, CardBasis basis, String language) {
  if (basis.source == CardBasis.fromScreen) return l.aiSummaryFromScreen;
  final said = switch (basis.source) {
    CardBasis.fromAssistant => null,
    Transcript.speech => l.aiSummaryFromSpeech(language),
    Transcript.translation ||
    Transcript.assistant => l.aiSummaryFromTranslation(language),
    _ => l.aiSummaryFromCaptions(language),
  };
  if (said == null) return null;
  return basis.screen ? l.aiSummaryWithScreen(said) : said;
}
