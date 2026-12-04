import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

/// What a failed request says to the user: one sentence for each kind, so
/// none falls through to a general error. The same file lives in Ember
/// (`apps/metube_desktop`); a change is made in both.
String aiFailureText(MTLocalizations l, AiFailure f) => switch (f.code) {
  // Not the provider's failures: the server the clip comes from, and the
  // phone's own speech model, each said as what it is.
  'server' => l.aiFailServer,
  'phone_audio' => l.hearPhoneAudio,
  'phone_engine' => l.hearPhoneEngine,
  'phone_model' => l.hearPhoneModelGone,
  'phone_busy' => l.hearPhoneBusy,
  _ => _byKind(l, f),
};

String _byKind(MTLocalizations l, AiFailure f) => switch (f.kind) {
  AiFailureKind.keyRejected => l.aiFailKeyRejected,
  AiFailureKind.outOfCredit => l.aiFailOutOfCredit,
  AiFailureKind.rateLimited => switch (f.retryAfter) {
    final wait? => l.aiFailRateLimited(wait.inSeconds.clamp(1, 3600)),
    null => l.aiFailRateLimitedSoon,
  },
  AiFailureKind.dailyQuota => l.aiFailDailyQuota,
  AiFailureKind.providerDown => l.aiFailProviderDown,
  AiFailureKind.modelUnavailable => l.aiFailModelUnavailable(
    mtName(f.model ?? ''),
  ),
  AiFailureKind.inputTooLong => l.aiFailInputTooLong,
  AiFailureKind.truncated =>
    f.spentOnThinking ? l.aiFailThinkingSpent : l.aiFailTruncated,
  AiFailureKind.refused => l.aiFailRefused,
  AiFailureKind.malformed => l.aiFailMalformed,
  AiFailureKind.notAProvider => l.aiFailNotAProvider,
  AiFailureKind.unreachable =>
    f.code == 'certificate' ? l.aiFailCertificate : l.aiFailUnreachable,
  AiFailureKind.cutAfterSend => l.aiFailCutAfterSend,
  AiFailureKind.localModelMissing => l.aiFailLocalModelMissing,
  AiFailureKind.localModelTooBig => l.aiFailLocalModelTooBig,
  AiFailureKind.localInputCut => l.aiFailLocalInputCut,
  AiFailureKind.blockedBySetting => switch (f.blockedBy) {
    AiBlockedBy.localOnly => l.aiFailLocalOnly,
    AiBlockedBy.plainHttpOutsideHome => l.aiFailPlainHttp,
    AiBlockedBy.otherHost || null => l.aiFailOtherHost,
    AiBlockedBy.privateClip => l.aiFailPrivateClip,
    AiBlockedBy.aiOff => l.aiFailAiOff,
    AiBlockedBy.dailyCap => l.aiFailDailyCap,
    AiBlockedBy.monthlyCap => l.aiFailMonthlyCap,
  },
  AiFailureKind.cancelled => l.aiFailCancelled,
  AiFailureKind.unknown => l.aiFailUnknown(
    mtName(f.code ?? '${f.status ?? '?'}'),
  ),
};

/// The sentence for a failure at an address the user runs: "your local
/// program" rather than "the provider" where that is what failed.
String aiFailureTextFor(MTLocalizations l, AiFailure f, {required bool local}) {
  if (local && f.kind == AiFailureKind.unreachable && f.code != 'certificate') {
    return l.aiFailUnreachableLocal;
  }
  return aiFailureText(l, f);
}
