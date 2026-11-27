import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../data/link/look_worker.dart';
import '../data/link/style_run.dart';
import '../data/screen/screen_data.dart';
import '../data/screen/screen_engine.dart';
import 'frame_take.dart';
import 'style_engine.dart';
import 'windows_ocr.dart';

/// On-screen text's Windows parts: frames by the player's engine (also
/// for an assistant's closer looks and a clip's style), Windows'
/// own reader, where the results are kept (`%APPDATA%\MeTube Ember\ai\
/// screen`, beside the transcripts) and where frames wait while they are
/// read (the machine's own folder), and the choice as saved.
Future<List<Override>> screenOverrides(
  KeyValueStore store, {
  required Directory local,
  required Directory roaming,
}) async {
  final sep = Platform.pathSeparator;
  return [
    frameTakerProvider.overrideWithValue(takeFrames),
    lookTakerProvider.overrideWithValue(takeLook),
    styleScannerProvider.overrideWithValue(scanStyle),
    momentTakerProvider.overrideWithValue(takeMoments),
    screenOcrProvider.overrideWithValue(readScreenText),
    ocrLanguagesProvider.overrideWithValue(installedOcrLanguages),
    screenStoreProvider.overrideWithValue(
      ScreenTextStore(Directory('${roaming.path}${sep}ai${sep}screen')),
    ),
    screenWorkProvider.overrideWithValue(
      Directory('${local.path}${sep}screen'),
    ),
    initialScreenOnProvider.overrideWithValue(await readScreenOn(store)),
  ];
}
