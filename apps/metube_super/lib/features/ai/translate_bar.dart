import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../transcripts/transcript_language.dart' show TranslateParts;
import 'translate_data.dart';
import 'translate_jobs.dart';
import 'translate_sheet.dart';

/// "+ Translate" beside the transcript's languages: shown while the clip
/// has a text to translate from, a language left to translate into, and
/// no translation under way; translation turned on, with a model.
class TranslateButton extends ConsumerWidget {
  const TranslateButton({
    super.key,
    required this.canonicalUrl,
    required this.title,
    required this.transcripts,
    required this.onAdded,
  });

  final String canonicalUrl;
  final String title;
  final List<Transcript> transcripts;
  final ValueChanged<Transcript> onAdded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offered = ref.watch(translateOfferedProvider);
    final busy = ref.watch(translateJobsProvider)[canonicalUrl]?.busy ?? false;
    if (!offered ||
        busy ||
        translationSource(transcripts) == null ||
        translationTargets(transcripts).isEmpty) {
      return const SizedBox.shrink();
    }
    final p = MTThemeX.of(context).palette;
    return TextButton.icon(
      onPressed: () => unawaited(
        askTranslation(
          context,
          ref,
          canonicalUrl: canonicalUrl,
          title: title,
          kept: transcripts,
          added: onAdded,
        ),
      ),
      style: TextButton.styleFrom(foregroundColor: p.accent),
      icon: const MTIcon(MTIcons.plus, size: 16),
      label: Text(context.mtl.translateAdd),
    );
  }
}

/// The translation under way under the languages, with its stop; one
/// that stopped, with how far it got and "continue". Nothing otherwise.
class TranslateNote extends ConsumerWidget {
  const TranslateNote({
    super.key,
    required this.canonicalUrl,
    required this.title,
    required this.transcripts,
    required this.onAdded,
  });

  final String canonicalUrl;
  final String title;
  final List<Transcript> transcripts;
  final ValueChanged<Transcript> onAdded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(translateJobsProvider)[canonicalUrl];
    if (job == null) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    // Isolated: an Arabic name in an English line took the colon and the
    // figures after it into its own direction.
    final language = mtName(mtSpokenLanguageName(job.to));
    final jobs = ref.read(translateJobsProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.sm),
      child: DecoratedBox(
        // A plain quiet box, as the cost reads in the sheet: no coloured
        // edge, which the drawings put on every new thing to point it out.
        decoration: BoxDecoration(
          color: p.bg,
          borderRadius: BorderRadius.circular(MTRadius.chip),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: MTSpace.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  job.busy
                      ? l.translateBusy(language, '${job.percent}')
                      : l.translateStopped(
                          language,
                          '${job.done}',
                          '${job.total}',
                        ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (job.busy)
                TextButton(
                  onPressed: () => jobs.cancel(canonicalUrl),
                  child: Text(l.cancel),
                )
              else ...[
                TextButton(
                  onPressed: () => unawaited(
                    askTranslation(
                      context,
                      ref,
                      canonicalUrl: canonicalUrl,
                      title: title,
                      kept: transcripts,
                      added: onAdded,
                      to: job.to,
                    ),
                  ),
                  child: Text(l.translateGoOn),
                ),
                IconButton(
                  onPressed: () => jobs.dismiss(canonicalUrl),
                  tooltip: l.dismiss,
                  icon: MTIcon(MTIcons.close, size: 16, color: p.ink2),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The translation parts of a transcript sheet for one clip: "+ Translate"
/// and the translation under way.
TranslateParts Function(List<Transcript>, ValueChanged<Transcript>)
translatePartsFor(String canonicalUrl, String title) =>
    (transcripts, added) => (
      action: TranslateButton(
        canonicalUrl: canonicalUrl,
        title: title,
        transcripts: transcripts,
        onAdded: added,
      ),
      note: TranslateNote(
        canonicalUrl: canonicalUrl,
        title: title,
        transcripts: transcripts,
        onAdded: added,
      ),
    );
