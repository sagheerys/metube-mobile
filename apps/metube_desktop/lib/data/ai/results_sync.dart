import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import '../sync_data.dart';
import '../transcripts_data.dart';
import 'card_data.dart';
import 'privacy_data.dart';

/// Reads a provider, from a widget's ref or a provider's alike.
typedef ResultsRead = T Function<T>(ProviderListenable<T> provider);

SyncResults? _sync(ResultsRead read) {
  final settings = read(syncSettingsProvider).valueOrNull;
  final store = read(aiArtifactStoreProvider);
  if (settings == null || !settings.on || store == null) return null;
  return SyncResults(
    folder: SyncFolder.at(settings.folder!),
    myId: settings.deviceId!,
    local: store,
  );
}

/// A result this computer made or changed by hand, put where the others
/// find it; nothing when sync is off.
Future<void> publishResult(ResultsRead read, ArtifactId id) async {
  final sync = _sync(read);
  final made = await sync?.local.read(id);
  if (sync == null || made == null) return;
  try {
    await sync.publish(made);
  } on FileSystemException {
    // Out of reach now; the next run publishes what is missing.
  }
}

/// Results the user deleted here: marked first, so the other devices drop
/// their copies and none hands them back, then taken out of this
/// computer's folder.
Future<void> forgetResults(ResultsRead read, Iterable<ArtifactId> ids) async {
  if (ids.isEmpty) return;
  await read(transcriptsGoneProvider)
      .mark([for (final id in ids) SyncResults.goneKey(id)]);
  final sync = _sync(read);
  if (sync == null) return;
  try {
    for (final id in ids) {
      await sync.unpublish(id);
    }
  } on FileSystemException {
    // A copy left in the folder is dropped by every device at its next
    // run: the mark travels in this computer's own file.
  }
}

/// **The results' part of a sync run**: what was deleted on any device
/// goes, what this computer made before sync was on is published once,
/// and the others' are taken where they beat this computer's.
Future<void> syncResults(
  Ref ref,
  SyncFolder folder,
  String myId,
  List<SyncDevice> others,
  SyncSnapshot merged,
) async {
  final store = ref.read(aiArtifactStoreProvider);
  if (store == null) return;
  final sync = SyncResults(folder: folder, myId: myId, local: store);
  final gone = TranscriptsGone.sinceIn(merged.transcriptsGone);
  if (merged.aiErasedAt > 0) await sync.unpublishErased(merged.aiErasedAt);
  var changed = (await sync.dropGone(gone)).isNotEmpty;
  final keys = ref.read(keyValueStoreProvider);
  if (await keys.getBool(_publishedKey) != true) {
    await sync.publishMissing(others);
    await keys.setBool(_publishedKey, true);
  }
  final taken = await sync.collect(
    others,
    aiErasedAt: merged.aiErasedAt,
    gone: gone,
  );
  changed = changed || taken.isNotEmpty;
  if (!changed) return;
  ref
    ..invalidate(clipCardProvider)
    ..invalidate(cardUrlsProvider)
    ..invalidate(searchedCardsProvider)
    ..invalidate(aiMadeProvider);
}

/// Whether the results made before sync was turned on were published.
const _publishedKey = 'ember_sync_results_published';
