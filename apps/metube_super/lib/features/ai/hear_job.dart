import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show TransferCancel;

/// One clip being heard, or how its last attempt ended.
final class HearJob {
  const HearJob({
    this.percent = 0,
    this.failure,
    this.silent = false,
    this.cancel,
    this.pull,
    this.said = false,
    this.waiting = false,
    this.phone = false,
  });

  final int percent;
  final AiFailure? failure;

  /// It ended with nobody speaking: a result, not a failure.
  final bool silent;
  final AiCancel? cancel;
  final TransferCancel? pull;

  /// What was said is kept, and only its translation failed: [failure]
  /// is the translation's.
  final bool said;

  /// Its turn has not come: one clip is heard at a time.
  final bool waiting;

  /// The phone's own model hears it. Nothing leaves the phone while it
  /// does, so neither "stop all AI" nor "local only" stops it; only its
  /// translation, which is sent, is held back by them.
  final bool phone;

  bool get busy => failure == null && !silent;
}
