import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../../router.dart';
import '../home/download_watcher.dart';
import '../home/notifications.dart';
import 'update_sheet.dart';
import 'update_state.dart';

/// The version on offer until it is installed or skipped; null for none.
/// The shell keeps a dot on Settings while it is set.
///
/// **It outlives the sheet's "Later"**, which forgets the release for the
/// rest of the run: read from the release alone, the dot would go out the
/// moment the sheet was put away, which is exactly when it is needed.
final updatePendingProvider = NotifierProvider<UpdatePendingNotifier, String?>(
  UpdatePendingNotifier.new,
);

class UpdatePendingNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(updateControllerProvider, _follow);
    return ref.read(updateControllerProvider).release?.version.toString();
  }

  void _follow(UpdateState? before, UpdateState now) {
    final offered = now.release?.version.toString();
    if (offered != null) {
      state = offered;
      // Only the check the app makes by itself is announced. One asked for
      // by hand passes through `checking`, and its answer is already in
      // front of whoever asked.
      if (before?.release == null && before?.phase != UpdatePhase.checking) {
        unawaited(_quietly(() => _notice().tell(offered)));
      }
      return;
    }
    final pending = state;
    if (pending == null) return;
    unawaited(
      _quietly(
        () => _settle(
          pending,
          nothingNewer:
              before?.phase == UpdatePhase.checking &&
              now.phase == UpdatePhase.idle,
        ),
      ),
    );
  }

  /// The release left the state: put away with "Later", which changes
  /// nothing here, or over, which takes the dot and the notification down.
  Future<void> _settle(String pending, {required bool nothingNewer}) async {
    final skipped = await ref.read(updatePrefsProvider).skippedVersion();
    // Another answer arrived while the store was being read.
    if (state != pending) return;
    if (ref.read(updateControllerProvider).release != null) return;
    final still = updateStillOffered(
      pending: pending,
      skipped: skipped,
      nothingNewer: nothingNewer,
    );
    if (still != null) return;
    state = null;
    await _notice().retract();
  }

  /// The words are the app's language, not the system's: the notification
  /// is built outside any screen.
  UpdateNotice _notice() {
    final notifications = ref.read(notificationsProvider);
    final l = mtLocalizationsFor(ref.read(settingsProvider).localeCode);
    return UpdateNotice(
      prefs: ref.read(updatePrefsProvider),
      allowed: notifications.allowed,
      post: (version) => notifications.showUpdate(
        title: l.updateVersionAvailable(version),
        body: l.updateNoticeBody,
        channelName: l.updates,
      ),
      withdraw: () => notifications.cancel(DownloadNotifications.updateId),
    );
  }

  /// A phone without the notifications plugin, storage that cannot be
  /// read, a screen already gone: the update is still offered in the app,
  /// and a fault here must not reach the check that caused it.
  Future<void> _quietly(Future<void> Function() work) async {
    try {
      await work();
    } on Object catch (e) {
      try {
        unawaited(
          ref
              .read(loggerProvider)
              .error('update notice failed', cause: e, tag: 'update'),
        );
      } on Object {
        // No logger in this environment.
      }
    }
  }
}

/// Where the sheet is raised from a notification, which is tapped outside
/// any screen: the root navigator's context. In the app it is the
/// router's navigator; a test overrides it with its own.
final updateNoticeNavigatorProvider = Provider<BuildContext? Function()>(
  (ref) =>
      () => router.routerDelegate.navigatorKey.currentContext,
);

/// A tapped update notification: false when [payload] is not one. It opens
/// the same sheet the settings row opens.
bool openUpdateNotice(WidgetRef ref, String payload) {
  if (payload != DownloadNotifications.updatePayload) return false;
  unawaited(_openOffer(ref));
  return true;
}

/// One tap is answered at a time. A second arriving before the first has
/// raised the sheet would not find it in the tree yet, and raise it again.
var _opening = false;

Future<void> _openOffer(WidgetRef ref) async {
  if (_opening) return;
  _opening = true;
  try {
    // "Later" forgot the release for this run, and a tap that started the
    // app finds none yet: it is asked for again, as the settings row does.
    if (ref.read(updateControllerProvider).release == null) {
      await ref.read(updateControllerProvider.notifier).checkNow();
    }
    if (ref.read(updateControllerProvider).release == null) return;
    // The shell's own check may have raised the sheet in this same moment;
    // a frame on, it is in the tree to be seen, and not raised twice.
    await WidgetsBinding.instance.endOfFrame;
    final context = ref.read(updateNoticeNavigatorProvider)();
    if (context == null || !context.mounted || _sheetIsUp(context)) return;
    showUpdateSheet(context);
  } on Object {
    // The screen went away under the tap: nothing left to open it on.
  } finally {
    _opening = false;
  }
}

bool _sheetIsUp(BuildContext context) {
  var up = false;
  void look(Element element) {
    if (up) return;
    if (element.widget is UpdateSheet) {
      up = true;
      return;
    }
    element.visitChildren(look);
  }

  context.visitChildElements(look);
  return up;
}
