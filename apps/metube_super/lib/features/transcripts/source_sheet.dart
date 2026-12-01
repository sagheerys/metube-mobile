import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show hearingModelName;
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import '../screen/screen_entry.dart';
import '../sync/phone_sync_settings.dart';
import 'refetch.dart';
import 'text_sources_state.dart';
import 'transcripts_state.dart';

/// The name of a text's [source] as the reader sees it.
String sourceName(MTLocalizations l, String source) => switch (source) {
  Transcript.speech => l.transcriptsManageSpeech,
  Transcript.translation => l.transcriptsManageTranslation,
  Transcript.assistant => l.transcriptsManageAssistant,
  _ => l.transcriptsManagePlatform,
};

/// Beside "Full transcript": where the text shown came from. Its sheet
/// switches between the sources kept for the shown language and fetches
/// the platform's text again. The language buttons stay as they are; the
/// phone transcribes nothing itself, so what a model heard arrives from
/// the computer.
class SourceButton extends ConsumerWidget {
  const SourceButton({super.key, required this.shown, required this.onPicked});

  final Transcript shown;

  /// Another source was picked, and is now the one this clip shows.
  final void Function(Transcript transcript) onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final name = sourceName(l, shown.source);
    return Semantics(
      button: true,
      label: l.textSourceButton(name),
      excludeSemantics: true,
      child: TextButton.icon(
        onPressed: () => unawaited(_open(context)),
        style: TextButton.styleFrom(
          foregroundColor: p.ink2,
          visualDensity: VisualDensity.compact,
        ),
        iconAlignment: IconAlignment.end,
        icon: const MTIcon(MTIcons.chevronDown, size: 16),
        label: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final app = ProviderScope.containerOf(context, listen: false);
    final url = shown.canonicalUrl;
    final store = await app.read(transcriptStoreProvider.future);
    final same = SourceChoice.ordered(
      await store.readLanguage(url, shown.language),
    );
    final item = await _itemOf(app, url);
    final syncOn = app.read(phoneSyncSettingsProvider).valueOrNull?.on ?? false;
    if (!context.mounted) return;
    final l = context.mtl;
    final picked = await showMTSheet<Object>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) => _SourceList(
        shown: shown,
        kept: same.isEmpty ? [shown] : same,
        refetch: item != null && item.onServer && item.serverFilename != null,
        syncOn: syncOn,
      ),
    );
    switch (picked) {
      case final Transcript t
          when !Transcript.sameSource(t.source, shown.source):
        await chooseSourceIn(app, t);
        onPicked(t);
      case _refetch when item != null:
        final found = await refetchTranscripts(app, item, [shown.language]);
        if (!context.mounted) return;
        showMTSnack(
          context,
          found == 0 ? l.transcriptRefetchNone : l.transcriptRefetchDone,
          type: found == 0 ? MTSnackType.info : MTSnackType.success,
        );
    }
  }

  static Future<LibraryItem?> _itemOf(ProviderContainer app, String url) async {
    try {
      for (final i in await app.read(libraryItemsProvider.future)) {
        if (i.canonicalUrl == url) return i;
      }
    } on Object {
      // Without the library there is no file to fetch from: the sheet
      // still switches between what is kept.
    }
    return null;
  }

  static const _refetch = 'refetch';
}

class _SourceList extends StatelessWidget {
  const _SourceList({
    required this.shown,
    required this.kept,
    required this.refetch,
    required this.syncOn,
  });

  final Transcript shown;
  final List<Transcript> kept;
  final bool refetch;
  final bool syncOn;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final platform = kept.any((t) => !t.machineMade);
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top: MTSpace.lg,
        bottom: mtSheetBottomPad(context),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: MTSpace.lg),
            child: Text(
              l.textSourceTitle(mtLanguageName(shown.language)),
              style: text.titleMedium,
            ),
          ),
          const SizedBox(height: MTSpace.sm),
          for (final t in kept)
            ListTile(
              leading: MTIcon(
                Transcript.sameSource(t.source, shown.source)
                    ? MTIcons.check
                    : MTIcons.transcript,
                color: Transcript.sameSource(t.source, shown.source)
                    ? p.accent
                    : p.ink3,
              ),
              title: Text(sourceName(l, t.source)),
              subtitle: t.model == null
                  ? null
                  : Text(
                      l.textSourceModel(mtLtrRun(hearingModelName(t.model))),
                    ),
              onTap: () => Navigator.pop(context, t),
            ),
          if (refetch) ...[
            Divider(height: 1, color: p.line),
            ListTile(
              leading: MTIcon(MTIcons.refresh, color: p.ink2),
              title: Text(platform ? l.textSourceRefetch : l.textSourceFetch),
              onTap: () => Navigator.pop(context, SourceButton._refetch),
            ),
          ],
          ScreenSourceRow(url: shown.canonicalUrl),
          if (syncOn)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MTSpace.lg,
                MTSpace.sm,
                MTSpace.lg,
                0,
              ),
              child: Text(
                l.textSourceFromEmber,
                style: text.bodySmall?.copyWith(color: p.ink3),
              ),
            ),
        ],
      ),
    );
  }
}
