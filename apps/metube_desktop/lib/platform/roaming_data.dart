import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../data/backup_data.dart';
import '../data/link/link_assistants.dart';
import '../data/link/link_settings.dart';
import '../data/link/link_snapshot.dart';
import '../data/transcripts_data.dart';

/// What lives in the roaming data folder (`%APPDATA%\MeTube Ember`): the
/// backups, the transcripts, and the library link. The link also needs the
/// companion beside the app's exe, the environment the assistants' settings
/// files are found from, and the choice as saved.
Future<List<Override>> roamingDataOverrides(
  KeyValueStore store,
  Directory roaming,
) async => [
  backupFolderProvider.overrideWithValue(Directory('${roaming.path}/backup')),
  transcriptStoreProvider.overrideWithValue(
    TranscriptStore(Directory('${roaming.path}/transcripts')),
  ),
  initialLinkSettingsProvider.overrideWithValue(await LinkSettings.read(store)),
  linkDataFolderProvider.overrideWithValue(roaming),
  companionExeProvider.overrideWithValue(
    File(
      '${File(Platform.resolvedExecutable).parent.path}'
      '${Platform.pathSeparator}metube-mcp.exe',
    ),
  ),
  assistantEnvironmentProvider.overrideWithValue(Platform.environment),
];
