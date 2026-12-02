import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart' show MediaDeleteRefusedException;
import 'package:mt_ui/mt_ui.dart';

/// Turns the core's classified exceptions into translated text (TRD §3.3).
/// **The only place** errors are translated; there are no scattered error
/// strings.
String errorText(MTLocalizations l10n, Object error) => switch (error) {
  // Matched before its parent AuthFailureException: a Cloudflare Access
  // refusal of the service token is not a wrong password.
  AccessRejectedException() => l10n.errAccessRejected,
  AuthFailureException() => l10n.errAuth,
  NotMeTubeServerException() => l10n.errNotMeTube,
  // Before its parent: a file gone from a working server is not a wrong
  // address.
  FileGoneException() => l10n.errFileGone,
  NoApiException() => l10n.errNoApi,
  NetworkException() => l10n.errNetwork,
  PlatformBlockedException() => l10n.errPlatformBlocked,
  PollTimeoutException() => l10n.errPollTimeout,
  CookiesTooLargeException() => l10n.cookiesTooLarge,
  UnsafeFilenameException() => l10n.errServer('unsafe filename'),
  // The first sentence only, isolated: yt-dlp's multi-line English
  // inside an Arabic line was cut and reordered ("unav [youtube]").
  ServerErrorException(:final detail) => l10n.errServer(
    detail == null ? '؟' : mtName(serverReason(detail)),
  ),
  CancelledException() => l10n.cancel,
  MediaDeleteRefusedException(:final left) => l10n.mediaDeleteRefused(left),
  _ => l10n.errorGeneric(error.toString()),
};
