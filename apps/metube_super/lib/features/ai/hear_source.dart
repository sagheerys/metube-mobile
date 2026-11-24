import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show hearingModelName;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../transcripts/transcripts_state.dart';

/// Under a text a model heard on a phone: which model and when, that its
/// times are near the words rather than on them, and the way to delete it
/// with its translation, which brings "Translate" back.
class HeardSource extends ConsumerWidget {
  const HeardSource({super.key, required this.shown, required this.onGone});

  final Transcript shown;

  /// Closes the sheet or panel once there is nothing left in it to show.
  final VoidCallback onGone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final loc = MaterialLocalizations.of(context);
    // The app's figures are Western ones, as the summary's foot writes
    // its date.
    final day = loc
        .formatShortMonthDay(shown.fetchedAt.toLocal())
        .replaceAllMapped(
          RegExp('[٠-٩]'),
          (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
        );
    final model = mtLtrRun(hearingModelName(shown.model));
    final style = text.labelSmall?.copyWith(color: p.ink3);
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: MTSpace.xs,
            runSpacing: MTSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                shown.source == Transcript.translation
                    ? l.hearSourceTranslated(model, day)
                    : l.hearSourceSaid(model, day),
                style: style,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(MTRadius.chip),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MTSpace.xs + 2,
                  ),
                  child: Text(
                    l.transcriptApproxTiming,
                    style: style?.copyWith(color: p.ink2),
                  ),
                ),
              ),
            ],
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: p.err,
              padding: EdgeInsets.zero,
            ),
            onPressed: () => unawaited(_delete(context, ref)),
            icon: const MTIcon(MTIcons.trash, size: 16),
            label: Text(l.hearDelete),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = context.mtl;
    final yes = await showMTConfirm(
      context,
      title: l.hearDeleteTitle,
      message: l.hearDeleteBody,
      confirmLabel: l.delete,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!yes) return;
    await ref.read(transcriptsServiceProvider).removeHeard(shown.canonicalUrl);
    onGone();
  }
}
