import 'update_prefs.dart';

/// **The system notification for a newer version**, with the rules every
/// app shares and the platform left to the caller: Android's notification
/// on the phones, Windows' on the desktop.
///
/// It is quiet by design. The check that finds a version runs at every
/// launch and return, so a notification per check would repeat for weeks;
/// one per version says it once and leaves the mark on the settings icon
/// to keep saying it.
class UpdateNotice {
  UpdateNotice({
    required this.prefs,
    required this.allowed,
    required this.post,
    this.withdraw,
  });

  final UpdatePrefs prefs;

  /// Whether a notification can be shown right now. The permission is
  /// never asked for on an update's account: without it nothing is posted
  /// and nothing is remembered, so a permission granted later still gets
  /// this version's notice.
  final Future<bool> Function() allowed;

  final Future<void> Function(String version) post;

  /// Takes the notification down; null where the platform cannot.
  final Future<void> Function()? withdraw;

  /// Posts for [version] unless it was already told of. True when posted.
  Future<bool> tell(String version) async {
    if (!await allowed()) return false;
    if (!await prefs.claimNotice(version)) return false;
    await post(version);
    return true;
  }

  /// The offer is over (skipped, or no longer the newest): a notification
  /// still promising it would open onto nothing.
  Future<void> retract() async => withdraw?.call();
}

/// The version still on offer once the offer has left the screen, or null
/// when it is over.
///
/// "Later" only puts the sheet away, so [pending] stays and the mark on
/// the settings icon with it. It ends when the user skipped that version
/// ([skipped] is the one muted), or when a check they asked for found
/// nothing newer after all ([nothingNewer]).
String? updateStillOffered({
  required String? pending,
  required String? skipped,
  required bool nothingNewer,
}) => pending == null || nothingNewer || skipped == pending ? null : pending;
