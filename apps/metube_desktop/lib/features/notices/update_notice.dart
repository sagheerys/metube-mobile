import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/notices.dart';
import '../../data/update_data.dart';
import '../../router.dart';

/// **A Windows notification for the version found at start**, once per
/// version, and only while the window is away: started with Windows into
/// the tray, or behind other windows. In front, the notice inside the
/// window says it, as every other notification of this app steps aside for
/// what the window already shows. A click brings the window back on the
/// Updates section.
///
/// [l] and [router] are taken by the caller before its first wait: the
/// notification outlives the screen that asked for it.
Future<void> tellUpdateFound(
  WidgetRef ref, {
  required MTLocalizations l,
  required GoRouter router,
  required String version,
}) async {
  try {
    final inFront = ref.read(windowInFrontProvider);
    final port = ref.read(noticePortProvider);
    final bringBack = ref.read(bringWindowBackProvider);
    Future<void> open() async {
      await bringBack();
      router.go(EmberSettingsPane.updates.route);
    }

    await UpdateNotice(
      prefs: ref.read(updatePrefsProvider),
      allowed: () async => !await inFront(),
      post: (version) => port.show(
        EmberNotice(
          title: l.updateVersionAvailable(version),
          body: l.updateNoticeBody,
          onClick: () => unawaited(open()),
        ),
      ),
    ).tell(version);
  } on Object {
    // Storage that cannot be read, or Windows refusing: the notice inside
    // the window and the dot on Settings say it all the same.
  }
}
