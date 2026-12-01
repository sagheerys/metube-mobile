import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../screen/screen_data.dart';
import '../sync/phone_sync.dart';
import '../transcripts/transcripts_state.dart';
import 'card_data.dart';
import 'auto_tags_data.dart';
import 'provider_data.dart';

/// "Stop all AI", read in main before the first frame.
final initialAiOffProvider = Provider<bool>((ref) => false);

final aiOffProvider = NotifierProvider<AiOff, bool>(AiOff.new);

/// **The switch at the head of the AI settings.** On, nothing is sent to a
/// provider. What was made stays readable. The same rule as Ember's.
class AiOff extends Notifier<bool> {
  @override
  bool build() => ref.read(initialAiOffProvider);

  Future<void> set(bool off) async {
    state = off;
    await ref.read(aiProviderStoreProvider).setOff(off);
  }
}

/// Where AI results are kept; overridden in main. A folder of its own, so
/// erasing them never reaches the ledger beside it.
final aiArtifactStoreProvider = Provider<ArtifactStore?>((ref) => null);

/// The answers a model gave that could not be read, kept on this device to
/// be copied into a report; overridden in main. Null (tests) keeps none.
final aiBadRepliesProvider = Provider<AiBadReplies?>((ref) => null);

final aiPrivateProvider = AsyncNotifierProvider<AiPrivate, PrivateList>(
  AiPrivate.new,
);

/// The private folders and tags, shared with the computer through sync.
class AiPrivate extends AsyncNotifier<PrivateList> {
  @override
  Future<PrivateList> build() {
    // A sync that brought a change from the computer shows here.
    ref.watch(phoneSyncReportProvider);
    return ref.read(aiProviderStoreProvider).private();
  }

  Future<void> set(PrivateList next) async {
    await ref.read(aiProviderStoreProvider).setPrivate(next);
    state = AsyncData(next);
    ref.read(phoneSyncProvider).nudge();
  }
}

Future<AiMade> _made(Ref ref) async => AiMade(
  artifacts: ref.read(aiArtifactStoreProvider),
  transcripts: await ref.read(transcriptStoreProvider.future),
  badReplies: ref.read(aiBadRepliesProvider),
  autoTags: ref.read(autoTagStoreProvider),
  screen: ref.read(screenStoreProvider),
);

/// How much AI made on this phone, for the line before erasing it.
final aiMadeProvider = FutureProvider<AiMadeCount>((ref) async {
  ref.watch(transcriptsRevisionProvider);
  // Counted once the transcripts are read: earlier, "nothing made yet"
  // would be said of a library that has some.
  await ref.watch(transcriptIndexProvider.future);
  return (await _made(ref)).count();
});

/// What the last erase reached, so it is caught up once on this phone.
const _eraseDoneKey = 'ai_erase_done';

final aiEraserProvider = Provider((ref) => AiEraser(ref));

class AiEraser {
  AiEraser(this._ref);

  final Ref _ref;

  /// **"Erase everything AI made"**: gone here now, and from every device
  /// that syncs, which reads the time and erases what was made before it.
  Future<AiMadeCount> eraseAll() async {
    final now = DateTime.now();
    final gone = await (await _made(_ref)).erase(before: now);
    final store = _ref.read(keyValueStoreProvider);
    await _ref
        .read(prefsMutexProvider)
        .run(
          () => store.setInt(SyncLocal.aiErasedKey, now.millisecondsSinceEpoch),
        );
    await _refresh();
    _ref.read(phoneSyncProvider).nudge();
    return gone;
  }

  /// Run by sync once the merge is in: an erase made on another device (or
  /// here) reaches this phone's files and its own folder in the sync
  /// folder, once.
  Future<void> catchUp(SyncTranscripts sync, int erasedAt) async {
    final store = _ref.read(keyValueStoreProvider);
    if (erasedAt <= 0 || (await store.getInt(_eraseDoneKey) ?? 0) >= erasedAt) {
      return;
    }
    await (await _made(_ref))
        .erase(before: DateTime.fromMillisecondsSinceEpoch(erasedAt));
    await sync.unpublishErased(erasedAt);
    await store.setInt(_eraseDoneKey, erasedAt);
    await _refresh();
  }

  /// The search index and the cards hold what was erased; they are read
  /// again.
  Future<void> _refresh() async {
    _ref
      ..invalidate(transcriptIndexProvider)
      ..invalidate(clipCardProvider)
      ..invalidate(cardUrlsProvider)
      ..invalidate(aiMadeProvider);
    _ref.read(transcriptsRevisionProvider.notifier).state++;
  }
}

/// The ledger and the AI results under the app's own folder, and "stop
/// all AI" as it was left.
Future<List<Override>> aiPrivacyOverrides(
  KeyValueStore store,
  Directory support,
) async => [
  aiArtifactStoreProvider.overrideWithValue(
    ArtifactStore(Directory('${support.path}/ai/results')),
  ),
  screenStoreProvider.overrideWithValue(
    ScreenTextStore(Directory('${support.path}/ai/screen')),
  ),
  // Under ai/, which Android's cloud backup leaves out.
  aiBadRepliesProvider.overrideWithValue(
    AiBadReplies(Directory('${support.path}/ai/bad_replies')),
  ),
  initialAiOffProvider.overrideWithValue(
    await store.getBool(AiProviderStore.offKey('')) ?? false,
  ),
];
