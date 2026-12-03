import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';

import '../di.dart';
import '../shell/open_web_link.dart';

/// When a star may be asked for, kept in the same store as the settings.
final starAskProvider = Provider<StarAsk>(
  (ref) => StarAsk(
    store: ref.watch(keyValueStoreProvider),
    mutex: ref.watch(prefsMutexProvider),
  ),
);

/// Opens one of the question's two pages in the browser.
final starPageOpenerProvider = Provider<Future<void> Function(String url)>(
  (ref) => openWebLink,
);

/// Goes up by one after each finished download is counted, so the library
/// checks again whether the question is due.
final finishedCountedProvider = StateProvider<int>((ref) => 0);

/// Counts a finished download for the star question: one this app sent
/// and the server completed. Never an error: a count that cannot be kept
/// only puts the question off, and must not reach the download's notice.
Future<void> countFinishedDownload(WidgetRef ref) async {
  try {
    final counted = ref.read(finishedCountedProvider.notifier);
    await ref.read(starAskProvider).countFinished();
    counted.state++;
  } on Object catch (fault) {
    logStarFault(() => ref.read(loggerProvider), fault);
  }
}

/// A fault in the question only puts it off: it is written to the log and
/// goes no further. The logging is defensive too, since a missing log must
/// not turn a fault nobody sees into one somebody does.
void logStarFault(MTLogger Function() logger, Object fault) {
  try {
    unawaited(logger().error('star question failed', cause: fault, tag: 'ui'));
  } on Object {
    return;
  }
}
