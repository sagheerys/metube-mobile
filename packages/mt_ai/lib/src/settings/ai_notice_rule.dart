/// After this long, work the user is not watching is worth telling them
/// about. A short summary done while they glanced away is not; a long
/// translation is, and neither needs its length known in advance.
const aiNoticeAfter = Duration(seconds: 20);

/// Whether a finished piece of AI work earns a notification.
///
/// Nothing when notifications are off, or while the user is looking at the
/// app: the work says it there. Automatic work (tags for each new clip, a
/// folder rule) never announces success, only a failure or a stop, so a
/// subscription that brings fifty clips brings no fifty notifications.
/// What the user asked for announces success after [aiNoticeAfter], and a
/// failure always, since no failure goes unseen.
bool aiNoticeWanted({
  required bool on,
  required bool looking,
  required bool automatic,
  required bool failed,
  required Duration took,
}) {
  if (!on || looking) return false;
  if (failed) return true;
  if (automatic) return false;
  return took >= aiNoticeAfter;
}
