import 'ai_secret.dart';

/// What the queue does after a failure of a kind.
enum AiQueueEffect {
  /// The next job can run.
  carryOn,

  /// Run more slowly; the provider asked for it.
  slowDown,

  /// Wait for something outside the app (the network, the model loading).
  wait,

  /// Stop every job until the user fixes the cause.
  stop,
}

/// Every way a request to a provider can fail, each with its own message in
/// the apps. None falls through to a generic error.
enum AiFailureKind {
  keyRejected(retries: 0, queue: AiQueueEffect.stop),
  outOfCredit(retries: 0, queue: AiQueueEffect.stop),
  rateLimited(retries: 3, queue: AiQueueEffect.slowDown),
  dailyQuota(retries: 0, queue: AiQueueEffect.stop),
  providerDown(retries: 3, queue: AiQueueEffect.carryOn),
  modelUnavailable(retries: 0, queue: AiQueueEffect.stop),
  inputTooLong(retries: 1, queue: AiQueueEffect.carryOn),

  /// The answer stopped at the output limit or the context window. When
  /// [AiFailure.spentOnThinking], a reasoning model used it all thinking.
  truncated(retries: 1, queue: AiQueueEffect.carryOn),
  refused(retries: 0, queue: AiQueueEffect.carryOn),

  /// Broken JSON, a missing field, an empty answer even after a clean stop.
  malformed(retries: 1, queue: AiQueueEffect.carryOn),

  /// The address answers, but not as a provider: a web page, a login
  /// portal, a redirect.
  notAProvider(retries: 0, queue: AiQueueEffect.stop),
  unreachable(retries: 3, queue: AiQueueEffect.wait),

  /// The request left and the answer never finished: it may be billed, so
  /// it is sent again once at most.
  cutAfterSend(retries: 1, queue: AiQueueEffect.carryOn),
  localModelMissing(retries: 0, queue: AiQueueEffect.stop),
  localModelTooBig(retries: 0, queue: AiQueueEffect.stop),

  /// The local program read less than it was sent and said nothing.
  localInputCut(retries: 1, queue: AiQueueEffect.carryOn),

  /// A setting of the user's own (local only, plain http outside the home)
  /// stopped the request before anything was sent.
  blockedBySetting(retries: 0, queue: AiQueueEffect.stop),
  cancelled(retries: 0, queue: AiQueueEffect.carryOn),
  unknown(retries: 0, queue: AiQueueEffect.carryOn);

  const AiFailureKind({required this.retries, required this.queue});

  /// How many times the same request may be sent again automatically.
  final int retries;
  final AiQueueEffect queue;
}

/// Which setting of the user's own stopped a request.
enum AiBlockedBy {
  localOnly,
  plainHttpOutsideHome,
  otherHost,

  /// The clip is in a private folder or has a private tag, and the
  /// provider is outside the home.
  privateClip,

  /// "Stop all AI" is on.
  aiOff,

  /// Automatic work reached its daily cap and waits for the user's yes.
  dailyCap,

  /// The month reached the cap the user set: nothing more is sent until
  /// it is raised or the month turns.
  monthlyCap,
}

/// A request that did not give an answer, and why.
final class AiFailure implements Exception {
  AiFailure(
    this.kind, {
    this.status,
    this.code,
    String? message,
    this.requestId,
    this.retryAfter,
    this.model,
    this.blockedBy,
    this.spentOnThinking = false,
    this.sent = false,
    this.keptReply,
  }) : _said = message == null ? null : scrubKeys(message),
       message = message == null ? null : _firstSentence(scrubKeys(message));

  final AiFailureKind kind;

  /// The HTTP status, when there was a reply.
  final int? status;

  /// The provider's own error type or code (`authentication_error`,
  /// `insufficient_quota`), which decides the kind more than the status.
  final String? code;

  /// The first sentence of the provider's message, keys removed: shown
  /// isolated in an unknown error and copied into a bug report.
  final String? message;

  /// The whole message, before [message] cut it to its first sentence: a
  /// key the cut split in two is still whole here for [withoutKey].
  final String? _said;
  final String? requestId;
  final Duration? retryAfter;
  final String? model;
  final AiBlockedBy? blockedBy;
  final bool spentOnThinking;

  /// True once the request body left the device: what the user is told
  /// may have been billed, and what the ledger counts.
  final bool sent;

  /// The name an answer that could not be read is kept under on this
  /// device (`AiBadReplies`), so the message can offer to copy it.
  final String? keptReply;

  /// This failure, pointing at the answer kept as [id].
  AiFailure withKeptReply(String id) => AiFailure(
    kind,
    status: status,
    code: code,
    message: _said,
    requestId: requestId,
    retryAfter: retryAfter,
    model: model,
    blockedBy: blockedBy,
    spentOnThinking: spentOnThinking,
    sent: sent,
    keptReply: id,
  );

  /// This failure with [key] removed from all a server wrote into it. The
  /// constructor removes what looks like a key; a key of a shape no pattern
  /// knows, as one for a program at home may be, is only found by its
  /// value, which the code that builds a failure from a reply never holds.
  AiFailure withoutKey(AiSecret? key) {
    String? clean(String? text) =>
        text == null ? null : scrubKeys(text, known: key);
    return AiFailure(
      kind,
      status: status,
      code: clean(code),
      message: clean(_said),
      requestId: clean(requestId),
      retryAfter: retryAfter,
      model: model,
      blockedBy: blockedBy,
      spentOnThinking: spentOnThinking,
      sent: sent,
      keptReply: keptReply,
    );
  }

  /// One technical line for "copy error details": no key, no content.
  String get details => [
    kind.name,
    if (status != null) 'HTTP $status',
    ?code,
    if (requestId != null) 'request $requestId',
    if (model case final m? when m.isNotEmpty) 'model $m',
    ?message,
  ].join(' · ');

  @override
  String toString() => 'AiFailure($details)';
}

String _firstSentence(String text) {
  final t = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  final end = RegExp(r'[.!?。؟](\s|$)').firstMatch(t);
  final s = end == null ? t : t.substring(0, end.start + 1);
  return s.length > 200 ? '${s.substring(0, 200)}…' : s;
}
