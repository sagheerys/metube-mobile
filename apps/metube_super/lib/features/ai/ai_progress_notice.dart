import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../home/download_watcher.dart';
import 'auto_tag_one.dart';
import 'card_jobs.dart';
import 'hear_jobs.dart';
import 'processing_rows.dart';
import 'processing_section.dart';
import 'provider_data.dart';
import 'translate_jobs.dart';

/// The foreground service's own notification, which the AI work's progress
/// takes over: one line in the shade, not the service's words and a second
/// line beside them. The service puts its words back when it starts again
/// for another holder, and takes the line away when it stops.
const aiProgressNoticeId = 1;

/// **How far the AI work is, while the user is away**: the clip under way,
/// the words "Processing" gives it, and a bar, from the downloads' silent
/// channel. In the app the section says it, so nothing is posted then.
final aiProgressNoticeProvider = Provider<void>((ref) {
  final notice = AiProgressNotice(
    show: (title, body, percent) async {
      final l = mtLocalizationsFor(ref.read(settingsProvider).localeCode);
      await ref
          .read(notificationsProvider)
          .showProgress(
            aiProgressNoticeId,
            title: title,
            body: body,
            channelName: l.activeDownloads,
            percent: percent,
          );
    },
    clear: () => ref.read(notificationsProvider).cancel(aiProgressNoticeId),
    on: () => ref.read(aiProviderStoreProvider).noticesOn(),
  );
  String words(ProcessingRow row) => processingStatus(
    mtLocalizationsFor(ref.read(settingsProvider).localeCode),
    row,
  );
  void apply() => unawaited(
    notice.update(
      ref.read(processingRowsProvider).where((r) => r.running).toList(),
      away: WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed,
      words: words,
    ),
  );
  // The jobs themselves, not "Processing": away from the app no frame is
  // drawn, and a provider built from others waits for one to update, so
  // the line would stand at its first percent (measured on the emulator).
  ref
    ..listen(translateJobsProvider, (_, _) => apply())
    ..listen(hearJobsProvider, (_, _) => apply())
    ..listen(cardJobsProvider, (_, _) => apply())
    ..listen(autoTagOneProvider, (_, _) => apply());
  final life = AppLifecycleListener(onStateChange: (_) => apply());
  ref.onDispose(life.dispose);
});

/// The rule of what the progress line says and when, apart from the
/// plugin, for the tests.
class AiProgressNotice {
  AiProgressNotice({required this.show, required this.clear, required this.on});

  final Future<void> Function(String title, String body, int? percent) show;
  final Future<void> Function() clear;
  final Future<bool> Function() on;

  String? _shown;
  var _posted = false;
  Future<void> _chain = Future.value();

  Future<void> update(
    List<ProcessingRow> running, {
    required bool away,
    required String Function(ProcessingRow row) words,
  }) => _chain = _chain.then((_) async {
    try {
      if (running.isEmpty) {
        // A line posted as the service stopped would stay with nothing
        // under way; the service's own cannot be cleared this way.
        if (_posted) await clear();
        _posted = false;
        _shown = null;
        return;
      }
      if (!away) {
        // Back in the app: the next time away posts again, over the words
        // the service may have put back meanwhile.
        _shown = null;
        return;
      }
      if (!await on()) return;
      final row = running.first;
      // A summary in parts says the part it is on; in one piece it cannot
      // say how far it is.
      final part = row.steps > 1 ? (row.step - 1) / row.steps : null;
      final progress = row.progress ?? part;
      final percent = row.waiting
          ? 0
          : progress == null
          ? null
          : (progress * 100).round();
      final title = mtName(row.title);
      final body = words(row);
      // The same words twice would be posted for nothing; Android throttles
      // an app that posts many times a second.
      final signature = '$title|$body|$percent';
      if (signature == _shown) return;
      _shown = signature;
      _posted = true;
      await show(title, body, percent);
    } on Object {
      // A phone without the plugin, or a refused permission: the section
      // says the same in the app.
    }
  });
}
