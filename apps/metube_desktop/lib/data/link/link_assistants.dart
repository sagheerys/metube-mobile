import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';

import 'link_snapshot.dart';

/// The companion an assistant starts: `metube-mcp.exe` beside the app's own
/// exe. Overridden in main; null in tests that do not need it.
final companionExeProvider = Provider<File?>((ref) => null);

/// The environment the assistants' settings files are found from; the
/// process environment in the app.
final assistantEnvironmentProvider = Provider<Map<String, String>>(
  (ref) => const {},
);

/// One assistant row on the link page.
class AssistantStatus {
  const AssistantStatus({
    required this.assistant,
    required this.place,
    required this.state,
  });

  final LinkedAssistant assistant;
  final AssistantPlace? place;
  final LinkState state;

  bool get installed => place?.installed ?? false;
}

/// Whether the companion is where the app expects it. An antivirus may
/// remove an unsigned exe it does not know.
final companionPresentProvider = FutureProvider<bool>((ref) async {
  final exe = ref.watch(companionExeProvider);
  return exe != null && await exe.exists();
});

/// Each assistant the page can link by itself, and how it stands now.
/// Refreshed after every link and unlink.
final assistantStatusProvider = FutureProvider<List<AssistantStatus>>((
  ref,
) async {
  final env = ref.watch(assistantEnvironmentProvider);
  final exe = ref.watch(companionExeProvider);
  return [
    for (final a in LinkedAssistant.values)
      await _statusOf(a, placeOf(a, env), exe),
  ];
});

Future<AssistantStatus> _statusOf(
  LinkedAssistant a,
  AssistantPlace? place,
  File? exe,
) async => AssistantStatus(
  assistant: a,
  place: place,
  state: place == null || exe == null
      ? LinkState.notLinked
      : await linkStateOf(place.settings, exe.path, shape: place.shape),
);

/// Links or unlinks [a], then refreshes the rows. Throws [SetupRefused]
/// when the assistant's file cannot be edited safely.
Future<void> setAssistantLinked(
  WidgetRef ref,
  AssistantStatus a, {
  required bool linked,
}) async {
  final place = a.place;
  final exe = ref.read(companionExeProvider);
  if (place == null || exe == null) return;
  try {
    if (linked) {
      await linkAssistant(place.settings, exe.path, shape: place.shape);
    } else {
      await unlinkAssistant(place.settings, shape: place.shape);
    }
  } finally {
    ref.invalidate(assistantStatusProvider);
  }
}

/// The companion's log entries, newest first, for "what the assistant
/// read". The page refreshes it while it is open.
final linkLogProvider = FutureProvider<List<LinkLogEntry>>((ref) async {
  final folder = ref.watch(linkDataFolderProvider);
  if (folder == null) return const [];
  return readLinkLog(LinkFiles(folder).log);
});

Future<void> clearLinkLogOf(WidgetRef ref) async {
  final folder = ref.read(linkDataFolderProvider);
  if (folder != null) await clearLinkLog(LinkFiles(folder).log);
  ref.invalidate(linkLogProvider);
}
