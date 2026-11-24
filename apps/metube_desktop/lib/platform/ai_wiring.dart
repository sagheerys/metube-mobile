import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../data/ai/batch_jobs.dart';
import '../data/ai/privacy_data.dart';
import '../data/ai/provider_data.dart';

/// The provider's ledger and the AI results, beside the other AI files in
/// Ember's data folder (`%APPDATA%\MeTube Ember\ai`), and "stop all AI"
/// as it was left.
Future<List<Override>> aiProviderOverrides(
  KeyValueStore store,
  Directory roaming,
) async {
  final sep = Platform.pathSeparator;
  final ai = '${roaming.path}${sep}ai';
  return [
    aiLedgerProvider.overrideWithValue(AiLedger(File('$ai${sep}ledger.json'))),
    // A folder of their own: erasing every result must not reach the
    // ledger or the screen text kept beside them.
    aiArtifactStoreProvider.overrideWithValue(
      ArtifactStore(Directory('$ai${sep}results')),
    ),
    // Outside the sync folder and the settings backup, like the results.
    aiBadRepliesProvider.overrideWithValue(
      AiBadReplies(Directory('$ai${sep}bad_replies')),
    ),
    // This computer's alone, like the ledger: never synced.
    aiQueueProvider.overrideWithValue(AiQueue(File('$ai${sep}queue.json'))),
    initialAiOffProvider.overrideWithValue(
      await store.getBool(AiProviderStore.offKey('ember_')) ?? false,
    ),
  ];
}
