import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../shell/open_web_link.dart';

import '../../data/ai/auto_tags_data.dart';
import '../../data/ai/card_data.dart';
import '../../data/ai/privacy_data.dart';
import '../../data/ai/results_sync.dart';
import '../../data/ai/translate_jobs.dart';
import '../../data/library_data.dart';
import '../../data/lists_data.dart';
import '../../data/screen/screen_data.dart';
import '../../data/speech/speech_queue.dart';
import '../../data/transcripts_data.dart';
import '../../di.dart';

/// What can be done to one clip, as the phone's item actions do it, with
/// this computer's indexes.
class ClipActions {
  ClipActions(this._ref);

  final Ref _ref;

  Future<void> toggleFavorite(String canonicalUrl) async {
    await _ref
        .read(tagsIndexProvider)
        .toggleTag(canonicalUrl, MTConstants.favoritesSystemTag);
    _ref.invalidate(libraryItemsProvider);
  }

  /// The clip on its own site, in the browser.
  Future<void> openOriginal(String canonicalUrl) => openWebLink(canonicalUrl);

  /// Deletes from the server **by the canonical URL from /history and
  /// nothing else**, then forgets what this computer kept about the clip.
  /// A clip still playing stops once the server has deleted it, not
  /// before: a refusal leaves it playing, and throws for the caller to say.
  Future<void> deleteFromServer(String canonicalUrl) async {
    final api = _ref.read(apiClientProvider);
    if (api == null) return;
    await api.delete([canonicalUrl]);
    final player = _ref.read(playerProvider);
    if (player.state.current?.canonicalUrl == canonicalUrl) {
      await player.stop();
    }
    await _prune(canonicalUrl);
    _ref.invalidate(historyProvider);
  }

  /// The phone's pruning rules: tags, cover, shape, position, offline
  /// entry and list lines go with the clip, so backups do not carry
  /// corpses. **A clip with a copy on this computer stays**, as local-only,
  /// with all of it; the path is checked on disk, not trusted.
  Future<void> _prune(String url) async {
    final offline = _ref.read(offlineIndexProvider);
    final path = (await offline.readAll())[url];
    if (path != null && path.isNotEmpty && await File(path).exists()) return;
    // A summary, translation or transcription under way stops, and none is
    // kept for a clip that is gone. Only a job that was started can run.
    if (_ref.exists(cardJobsProvider)) {
      _ref.read(cardJobsProvider.notifier).forget(url);
    }
    if (_ref.exists(translateJobsProvider)) {
      _ref.read(translateJobsProvider.notifier).forget(url);
    }
    if (_ref.exists(speechQueueProvider)) {
      await _ref.read(speechQueueProvider.notifier).cancel(url);
    }
    final results = _ref.read(aiArtifactStoreProvider);
    // Marked first, or the other devices would hand its summary back.
    await forgetResults(_ref.read, [
      for (final a in await results?.readFor(url) ?? const <Artifact>[])
        if (SyncResults.kinds.contains(a.id.kind)) a.id,
    ]);
    await results?.removeWhere((a) => a.id.canonicalUrl == url);
    _ref.invalidate(cardUrlsProvider);
    // Its transcripts go with it on every synced device, and what was read
    // off its screen here.
    final transcripts = _ref.read(transcriptStoreProvider);
    if (transcripts != null &&
        (await transcripts.removeEverywhere({
          url,
        }, _ref.read(transcriptsGoneProvider))).isNotEmpty) {
      _ref
        ..invalidate(transcriptIndexProvider)
        ..invalidate(transcriptForProvider);
    }
    await _ref.read(screenStoreProvider)?.remove(url);
    // And the AI's tags on it, or the tag list keeps counting a clip
    // nobody can find.
    await _ref.read(autoTagStoreProvider).forgetClips([url]);
    _ref.invalidate(autoTagViewProvider);
    await _ref.read(artworkIndexProvider).removeKeysAndFiles([url]);
    await _ref.read(keptCoverIndexProvider).removeKeysAndFiles([url]);
    await _ref.read(tagsIndexProvider).removeKey(url);
    await _ref.read(mediaShapeIndexProvider).removeKey(url);
    await PlaybackPositionStore(
      store: _ref.read(keyValueStoreProvider),
      mutex: _ref.read(prefsMutexProvider),
    ).clear(url);
    await offline.removeKey(url);
    // And the saved lists, or the dead line stays and is skipped as broken
    // each time the list plays.
    await _ref.read(playlistsStoreProvider).removeFromAll([url]);
    _ref.invalidate(playlistsProvider);
  }
}

final clipActionsProvider = Provider((ref) => ClipActions(ref));
