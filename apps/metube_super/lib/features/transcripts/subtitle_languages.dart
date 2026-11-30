import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/translate_bar.dart';
import '../ai/translate_data.dart';
import '../ai/translate_sheet.dart';
import 'subtitles.dart';
import 'transcripts_state.dart';

/// "Language" in the subtitles sheet (a long press on CC): the clip's
/// languages, each with where it came from, the one on screen ticked, and
/// "Translate into another language…". The language button on the player
/// still moves to the next with a tap; there is no list of them there.
class SubtitleLanguages extends ConsumerWidget {
  const SubtitleLanguages({
    super.key,
    required this.canonicalUrl,
    required this.title,
  });

  final String canonicalUrl;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(transcriptsRevisionProvider);
    final kept =
        ref
            .watch(transcriptIndexProvider)
            .valueOrNull
            ?.shownFor(canonicalUrl) ??
        const [];
    if (kept.isEmpty) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final prefs = ref.watch(subtitlePrefsProvider);
    final offered = ref.watch(translateOfferedProvider);
    final canTranslate =
        offered &&
        translationSource(kept) != null &&
        translationTargets(kept).isNotEmpty;
    return ValueListenableBuilder(
      valueListenable: prefs.language,
      builder: (context, chosen, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MTSpace.lg),
          Text(l.language, style: text.titleSmall),
          for (final t in kept)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(mtSpokenLanguageName(t.language)),
              subtitle: switch (t.source) {
                Transcript.translation => Text(
                  l.translateMachineTrack,
                  style: text.bodySmall,
                ),
                Transcript.assistant => Text(
                  l.transcriptsManageAssistant,
                  style: text.bodySmall,
                ),
                _ when t.machineMade => Text(
                  l.translateFromSpeech,
                  style: text.bodySmall,
                ),
                _ => null,
              },
              trailing: (chosen ?? kept.first.language) == t.language
                  ? MTIcon(MTIcons.check, color: p.accent)
                  : null,
              onTap: () => prefs.language.value = t.language,
            ),
          if (canTranslate)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.translateToOther),
              onTap: () => unawaited(
                askTranslation(
                  context,
                  ref,
                  canonicalUrl: canonicalUrl,
                  title: title,
                  kept: kept,
                ),
              ),
            ),
          TranslateNote(
            canonicalUrl: canonicalUrl,
            title: title,
            transcripts: kept,
            onAdded: (_) {},
          ),
        ],
      ),
    );
  }
}
