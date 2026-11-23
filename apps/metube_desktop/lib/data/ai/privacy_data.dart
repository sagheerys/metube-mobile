import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../screen/screen_data.dart';
import '../sync_data.dart';
import '../transcripts_data.dart';
import 'auto_tags_data.dart';
import 'card_data.dart';
import 'provider_data.dart';

/// "Stop all AI", read in main before the first frame: the link snapshot
/// must never be written for a moment while it is on.
final initialAiOffProvider = Provider<bool>((ref) => false);

final aiOffProvider = NotifierProvider<AiOff, bool>(AiOff.new);

/// **The switch at the head of the AI settings.** On, nothing is sent to a
/// provider, the linked assistant reads nothing, and the local work
/// (transcription, screen reading, preparing clips) stops. What was made
/// stays readable.
class AiOff extends Notifier<bool> {
  @override
  bool build() => ref.read(initialAiOffProvider);

  Future<void> set(bool off) async {
    state = off;
    await ref.read(aiProviderStoreProvider).setOff(off);
  }
}

/// Where AI results (summaries and the like) are kept; overridden in main.
/// Its own folder, so erasing them never reaches the ledger beside it.
final aiArtifactStoreProvider = Provider<ArtifactStore?>((ref) => null);

/// The answers a model gave that could not be read, kept on this device to
/// be copied into a report; overridden in main. Null (tests) keeps none.
final aiBadRepliesProvider = Provider<AiBadReplies?>((ref) => null);

final aiPrivateProvider = AsyncNotifierProvider<AiPrivate, PrivateList>(
  AiPrivate.new,
);

/// The private folders and tags, shared with the phone through sync.
class AiPrivate extends AsyncNotifier<PrivateList> {
  @override
  Future<PrivateList> build() {
    // A sync that brought a change from the phone shows here.
    ref.watch(syncReportProvider);
    return ref.read(aiProviderStoreProvider).private();
  }

  Future<void> set(PrivateList next) async {
    await ref.read(aiProviderStoreProvider).setPrivate(next);
    state = AsyncData(next);
    unawaited(ref.read(emberSyncProvider).run());
  }
}

AiMade _made(Ref ref) => AiMade(
  artifacts: ref.read(aiArtifactStoreProvider),
  transcripts: ref.read(transcriptStoreProvider),
  screen: ref.read(screenStoreProvider),
  badReplies: ref.read(aiBadRepliesProvider),
  autoTags: ref.read(autoTagStoreProvider),
);

/// How much AI made on this computer, for the line before erasing it.
final aiMadeProvider = FutureProvider<AiMadeCount>((ref) async {
  // Counted once the transcripts are read: earlier, "nothing made yet"
  // would be said of a library that has some.
  await ref.watch(transcriptIndexProvider.future);
  return _made(ref).count();
});

/// What the last erase reached, so it is caught up once on this computer.
const _eraseDoneKey = 'ember_ai_erase_done';

final aiEraserProvider = Provider((ref) => AiEraser(ref));

class AiEraser {
  AiEraser(this._ref);

  final Ref _ref;

  /// **"Erase everything AI made"**: gone here now, and from every device
  /// that syncs, which reads the time and erases what was made before it.
  Future<AiMadeCount> eraseAll() async {
    final now = DateTime.now();
    final gone = await _made(_ref).erase(before: now);
    final store = _ref.read(keyValueStoreProvider);
    await _ref
        .read(prefsMutexProvider)
        .run(
          () => store.setInt(SyncLocal.aiErasedKey, now.millisecondsSinceEpoch),
        );
    _refresh();
    unawaited(_ref.read(emberSyncProvider).run());
    return gone;
  }

  /// Run by sync once the merge is in: an erase made on another device (or
  /// here) reaches this computer's files and its own folder in the sync
  /// folder, once.
  Future<void> catchUp(SyncTranscripts sync, int erasedAt) async {
    final store = _ref.read(keyValueStoreProvider);
    if (erasedAt <= 0 || (await store.getInt(_eraseDoneKey) ?? 0) >= erasedAt) {
      return;
    }
    await _made(_ref)
        .erase(before: DateTime.fromMillisecondsSinceEpoch(erasedAt));
    await sync.unpublishErased(erasedAt);
    await store.setInt(_eraseDoneKey, erasedAt);
    _refresh();
  }

  void _refresh() => _ref
    ..invalidate(transcriptIndexProvider)
    ..invalidate(aiMadeProvider)
    ..invalidate(autoTagViewProvider)
    ..invalidate(clipCardProvider)
    ..invalidate(cardUrlsProvider);
}
