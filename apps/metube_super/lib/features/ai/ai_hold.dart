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
/// summary or a clip's tags run, the foreground service is held; the
/// phone hearing a clip itself holds it under its own name, as it sends
/// nothing.
final aiHoldProvider = Provider<void>((ref) {
  bool running() =>
      ref.read(translateJobsProvider).values.any((j) => j.busy) ||
      ref.read(hearJobsProvider).values.any((j) => j.busy && !j.phone) ||
      ref.read(cardJobsProvider).values.any((j) => j.busy) ||
      ref.read(autoTagOneProvider).busy.isNotEmpty;
  bool hearing() =>
      ref.read(hearJobsProvider).values.any((j) => j.busy && j.phone);

  void apply() {
    final hold = ref.read(backgroundHoldProvider);
    unawaited(hold.set(BackgroundHold.ai, running()));
    unawaited(hold.set(BackgroundHold.speech, hearing()));
  }

  ref
    ..listen(translateJobsProvider, (_, _) => apply())
    ..listen(hearJobsProvider, (_, _) => apply())
    ..listen(cardJobsProvider, (_, _) => apply())
    ..listen(autoTagOneProvider, (_, _) => apply());
});
