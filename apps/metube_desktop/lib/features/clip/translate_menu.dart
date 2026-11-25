import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/provider_data.dart';
import '../../data/ai/translate_data.dart';
import '../../data/ai/translate_jobs.dart';
import '../../data/library_data.dart';
import '../../shell/context_menu.dart';
import 'translate_dialogs.dart';

const _stop = 'tstop';
const _other = 'tother';
const _go = 'tgo:';

/// The settings [translateEntries] reads, loaded: the menu is built at
/// once, and a switch still loading read as "off" hid the group the first
/// time it opened.
Future<void> translateReady(WidgetRef ref) async {
  await ref.read(translateOnProvider.future);
  await ref.read(translateWishesProvider.future);
  await ref.read(aiProviderStateProvider.future);
}

/// The group at the end of the subtitle options: the translation under
/// way with its stop, one that stopped with its "continue", or
/// "translate into" the language offered first and "another language".
/// Empty when the clip has nothing to translate from, or translation is
/// off or has no model.
List<EmberMenuEntry<String>> translateEntries(
  WidgetRef ref,
  MTLocalizations l,
  String canonicalUrl,
  List<Transcript> kept,
) {
  final job = ref.read(translateJobsProvider)[canonicalUrl];
  final offered = ref.read(translateOfferedProvider);
  final source = translationSource(kept);
  if (job == null && (!offered || source == null)) return const [];
  final targets = translationTargets(kept);
  final first = ref.read(translateFirstLanguageProvider);
  // Language names isolated: an Arabic one in an English line took the
  // figures after it into its own direction.
  return [
    const EmberMenuEntry.divider(),
    if (job case final j? when j.busy)
      EmberMenuEntry(
        _stop,
        null,
        l.translateRunning(mtName(mtSpokenLanguageName(j.to)), '${j.percent}'),
        // Counts on while the menu stays open; once whole the job is gone,
        // and the line reads its end until the menu closes.
        live: (ref) {
          final now = ref.watch(translateJobsProvider)[canonicalUrl];
          return l.translateRunning(
            mtName(mtSpokenLanguageName(j.to)),
            '${now == null ? 100 : now.percent}',
          );
        },
      )
    else if (job case final j? when offered && source != null)
      EmberMenuEntry(
        '$_go${j.to}',
        MTIcons.refresh,
        l.translateResume(
          mtName(mtSpokenLanguageName(j.to)),
          '${j.done}',
          '${j.total}',
        ),
      ),
    if (offered && source != null && !(job?.busy ?? false)) ...[
      if (targets.contains(first) && job?.to != first)
        EmberMenuEntry(
          '$_go$first',
          null,
          l.translateTo(mtSpokenLanguageName(first)),
        ),
      EmberMenuEntry(_other, null, l.translateToOther),
    ],
  ];
}

/// Whether [choice] was one of [translateEntries]: then it is acted on.
bool isTranslateChoice(String choice) =>
    choice == _stop || choice == _other || choice.startsWith(_go);

/// What a choice from [translateEntries] does: stops, or asks the
/// language and then the cost, and starts. Nothing is sent before the
/// user presses "Translate".
Future<void> onTranslateChoice(
  BuildContext context,
  WidgetRef ref,
  PlaylistItem item,
  List<Transcript> kept,
  String choice,
) async {
  final url = item.canonicalUrl;
  if (choice == _stop) {
    ref.read(translateJobsProvider.notifier).cancel(url);
    return;
  }
  final to = choice == _other
      ? await pickTranslationLanguage(context, translationTargets(kept))
      : choice.substring(_go.length);
  if (to == null || !context.mounted) return;
  final source = translationSource(kept);
  if (source == null) return;
  if (!await confirmTranslation(context, url, to)) return;
  await ref
      .read(translateJobsProvider.notifier)
      .start(
        clip: translateClipOf(
          ref.read(libraryItemsProvider).valueOrNull ?? const [],
          url,
        ),
        title: item.title,
        source: source,
        to: to,
      );
}
