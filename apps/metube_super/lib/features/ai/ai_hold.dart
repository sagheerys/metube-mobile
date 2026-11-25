import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../home/background_hold.dart';
import 'auto_tag_one.dart';
import 'card_jobs.dart';
import 'hear_jobs.dart';
import 'translate_jobs.dart';

/// Keeps the phone's AI work going after the user leaves the app.
///
/// Measured on the emulator: with a translation under way, the request
/// after the user pressed Home went out two seconds later, then nothing
/// for two minutes; back in the app the translation said it had stopped
/// and waited for "Continue". So while a translation, a listening, a
/// summary or a clip's tags run, the foreground service is held.
final aiHoldProvider = Provider<void>((ref) {
  bool running() =>
      ref.read(translateJobsProvider).values.any((j) => j.busy) ||
      ref.read(hearJobsProvider).values.any((j) => j.busy) ||
      ref.read(cardJobsProvider).values.any((j) => j.busy) ||
      ref.read(autoTagOneProvider).busy.isNotEmpty;

  void apply() => unawaited(
    ref.read(backgroundHoldProvider).set(BackgroundHold.ai, running()),
  );

  ref
    ..listen(translateJobsProvider, (_, _) => apply())
    ..listen(hearJobsProvider, (_, _) => apply())
    ..listen(cardJobsProvider, (_, _) => apply())
    ..listen(autoTagOneProvider, (_, _) => apply());
});
