import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show hearingModelName;
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/library_data.dart';
import '../../data/speech/speech_queue.dart';
import '../../data/speech/speech_settings.dart';
import '../../data/text_sources_data.dart';
import '../../data/transcripts_data.dart';
import '../../shell/context_menu.dart';
import 'text_source_refetch.dart';

/// The name of a text's [source] as the reader sees it.
String sourceName(MTLocalizations l, String source) => switch (source) {
  Transcript.speech => l.transcriptsManageSpeech,
  Transcript.translation => l.transcriptsManageTranslation,
  _ => l.transcriptsManagePlatform,
};

/// Above a clip's transcript: the language and source shown, in one
/// button. Its menu switches between every language and source this
/// computer keeps for the clip, adds a speech transcript beside the
/// platform's, and fetches the platform's text again. The default is the
/// platform's text; what is picked here is kept for the clip and synced.
class TextSourceButton extends ConsumerWidget {
  const TextSourceButton({super.key, required this.shown});

  final Transcript shown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final label = mtMetaLine([
      mtSpokenLanguageName(Transcript.baseLanguage(shown.language)),
      sourceName(l, shown.source),
    ]);
    return Semantics(
      button: true,
      label: l.textSourceButton(label),
      excludeSemantics: true,
      child: Builder(
        builder: (button) => MTLinkButton(
          label: label,
          icon: MTIcons.chevronDown,
          onPressed: () => unawaited(_open(button, ref)),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext button, WidgetRef ref) async {
    final l = button.mtl;
    final url = shown.canonicalUrl;
    final all = await ref.read(clipSourcesProvider(url).future);
    final item = _itemOf(await ref.read(libraryItemsProvider.future), url);
    final speechOn = ref.read(speechSettingsProvider).on;
    final queued = ref
        .read(speechQueueProvider)
        .tasks
        .any((t) => t.canonicalUrl == url);
    final byLanguage = <String, List<Transcript>>{};
    for (final t in [shown, ...all]) {
      final same = byLanguage[t.language] ??= [];
      if (!same.any((o) => Transcript.sameSource(o.source, t.source))) {
        same.add(t);
      }
    }
    final heard = byLanguage[shown.language]!.any((t) => t.isSpeech);
    final platform = byLanguage[shown.language]!.any((t) => !t.machineMade);
    if (!button.mounted) return;
    final box = button.findRenderObject()! as RenderBox;
    final at = box.localToGlobal(box.size.bottomCenter(Offset.zero));
    final choice = await showEmberMenu<Object>(button, at, [
      for (final MapEntry(key: language, value: kept)
          in byLanguage.entries) ...[
        EmberMenuEntry.heading(
          mtSpokenLanguageName(Transcript.baseLanguage(language)),
        ),
        for (final t in SourceChoice.ordered(kept))
          EmberMenuEntry<Object>(
            t,
            _isShown(t) ? MTIcons.check : null,
            sourceName(l, t.source),
            note: t.model == null ? null : hearingModelName(t.model),
          ),
      ],
      const EmberMenuEntry.divider(),
      if (speechOn && item != null && !heard && !queued)
        EmberMenuEntry<Object>(_add, MTIcons.mic, l.textSourceAddSpeech),
      if (item?.serverFilename != null)
        EmberMenuEntry<Object>(
          _refetch,
          MTIcons.refresh,
          platform ? l.textSourceRefetch : l.textSourceFetch,
        ),
    ]);
    if (choice == null || !button.mounted) return;
    final app = ProviderScope.containerOf(button, listen: false);
    final host = Navigator.of(button).context;
    switch (choice) {
      case Transcript t:
        app.read(readingLanguageProvider(url).notifier).state = t.language;
        await chooseSourceIn(app, t);
      case _add when item != null:
        await app.read(speechQueueProvider.notifier).add(item);
        if (host.mounted) {
          showMTNotice(host, message: l.textSourceAddSpeechQueued);
        }
      case _refetch when item != null:
        await refetchPlatformText(app, host, item, shown.language);
    }
  }

  bool _isShown(Transcript t) =>
      t.language == shown.language &&
      Transcript.sameSource(t.source, shown.source);

  LibraryItem? _itemOf(List<LibraryItem> items, String url) {
    for (final i in items) {
      if (i.canonicalUrl == url) return i;
    }
    return null;
  }

  static const _add = 'add';
  static const _refetch = 'refetch';
}
