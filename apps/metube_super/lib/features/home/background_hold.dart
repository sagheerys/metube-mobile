import 'dart:async';

import 'package:flutter_background/flutter_background.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart' show mtLocalizationsFor;

import '../../di.dart';

/// What the service is holding, which its notification names: [speech]
/// is the phone hearing a clip itself, which sends nothing, so it is not
/// called AI work.
enum BackgroundWork { downloads, ai, speech }

/// One foreground service for everything that must go on after the user
/// leaves: downloads on the server, the copy a share makes, and AI work.
/// Android freezes an app in the background seconds after it leaves, so
/// without it a pull stops and starts again from nothing on return, and a
/// translation stops at the part it was on.
///
/// Each holder says whether it needs the service; it runs while any does.
/// Two owners switching one service would stop it under each other.
class BackgroundHold {
  BackgroundHold({required this.start, required this.stop});

  /// True when the service is running, its notification naming [work].
  final Future<bool> Function(BackgroundWork work) start;
  final Future<void> Function() stop;

  /// The holder for AI work. Alone, the notification says AI work goes on;
  /// with a download beside it, the download's words stay.
  static const ai = 'ai';

  /// The holder for the phone hearing a clip with its own model. Alone, the
  /// notification says so; beside other AI work, that work's words stay.
  static const speech = 'speech';

  final _holders = <String>{};
  BackgroundWork? _running;
  Future<void> _chain = Future.value();

  Future<void> set(String holder, bool needed) {
    needed ? _holders.add(holder) : _holders.remove(holder);
    return _chain = _chain.then((_) => _apply());
  }

  Future<void> _apply() async {
    final wanted = _holders.isEmpty
        ? null
        : _holders.every((h) => h == speech)
        ? BackgroundWork.speech
        : _holders.every((h) => h == ai || h == speech)
        ? BackgroundWork.ai
        : BackgroundWork.downloads;
    // A start that failed leaves it off, so the next call tries again.
    if (wanted == _running) return;
    // The notification's words are fixed when the service starts, so a
    // change of what it holds starts it again with the right ones.
    if (_running != null) {
      await stop();
      _running = null;
    }
    if (wanted != null && await start(wanted)) _running = wanted;
  }
}

final backgroundHoldProvider = Provider<BackgroundHold>((ref) {
  final logger = ref.watch(loggerProvider);
  return BackgroundHold(
    start: (work) async {
      try {
        final texts = mtLocalizationsFor(ref.read(settingsProvider).localeCode);
        final ready = await FlutterBackground.initialize(
          androidConfig: FlutterBackgroundAndroidConfig(
            notificationTitle: work == BackgroundWork.downloads
                ? texts.downloadingTitle
                : texts.aiBackgroundTitle,
            notificationText: switch (work) {
              BackgroundWork.downloads => texts.backgroundDownload,
              BackgroundWork.ai => texts.aiBackgroundText,
              BackgroundWork.speech => texts.processingHearing,
            },
            notificationImportance: AndroidNotificationImportance.normal,
            notificationIcon: const AndroidResource(
              name: 'ic_stat_metube',
              defType: 'drawable',
            ),
            enableWifiLock: true,
            // No battery-optimisation exemption: an intrusive system dialog,
            // and the foreground service alone carries a download session.
            shouldRequestBatteryOptimizationsOff: false,
          ),
        );
        if (ready) await FlutterBackground.enableBackgroundExecution();
        return ready;
      } catch (e) {
        // A refused permission or an unsupported device: the work still
        // runs while the app is open, as it did before.
        await logger.error('background mode failed', cause: e, tag: 'download');
        return false;
      }
    },
    stop: () async {
      try {
        if (FlutterBackground.isBackgroundExecutionEnabled) {
          await FlutterBackground.disableBackgroundExecution();
        }
      } catch (e) {
        await logger.error('background mode failed', cause: e, tag: 'download');
      }
    },
  );
});
