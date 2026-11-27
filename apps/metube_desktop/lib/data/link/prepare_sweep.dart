import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';

/// What earlier sessions left in the prepared folder, tidied: frames past
/// their time and failures older than a day are erased, a clip left half
/// done by a closed app is marked as such, and the oldest go once all of
/// them pass [PrepareLimits.maxBytes]. Clips in [busy] are left alone.
/// Returns the statuses that remain.
Future<List<PrepareStatus>> sweepPrepared(
  PrepareFiles files,
  DateTime now, {
  required Set<String> busy,
}) async {
  if (!await files.prepared.exists()) return const [];
  final kept = <PrepareStatus>[];
  await for (final entry in files.prepared.list()) {
    if (entry is! Directory) continue;
    final clip = entry.uri.pathSegments.where((p) => p.isNotEmpty).last;
    if (busy.contains(clip)) continue;
    final s = SnapshotClip.isClipId(clip) ? await files.readStatus(clip) : null;
    final stale =
        s == null ||
        s.isExpired(now) ||
        (s.state == PrepareState.failed &&
            now.difference(s.askedAt) > PrepareLimits.frameLife);
    if (stale) {
      await deleteQuietly(entry);
      continue;
    }
    final halfDone =
        s.state == PrepareState.working || s.state == PrepareState.waiting;
    final left = halfDone
        ? s.copyWith(state: PrepareState.failed, failure: PrepareFailure.closed)
        : s;
    if (halfDone) await files.writeStatus(left);
    kept.add(left);
  }
  return _underLimit(files, kept);
}

Future<List<PrepareStatus>> _underLimit(
  PrepareFiles files,
  List<PrepareStatus> kept,
) async {
  var total = 0;
  final sizes = <String, int>{};
  for (final s in kept) {
    var size = 0;
    await for (final f in files.folderOf(s.clip).list()) {
      if (f is File) size += await f.length();
    }
    sizes[s.clip] = size;
    total += size;
  }
  final left = [...kept];
  final oldest = [...kept]..sort((a, b) => a.askedAt.compareTo(b.askedAt));
  for (final s in oldest) {
    if (total <= PrepareLimits.maxBytes) break;
    total -= sizes[s.clip]!;
    left.remove(s);
    await deleteQuietly(files.folderOf(s.clip));
  }
  return left;
}

/// Beside a clip's folder, so it survives the folder being emptied.
File prepareStopFile(PrepareFiles files, String clip) =>
    File('${files.folderOf(clip).path}.stop');

/// When a request was written and whether it asks for the clip's style
/// too, or null for a file that is not a request.
Future<({DateTime at, bool style})?> readRequest(File request) async {
  try {
    if (await request.length() > 4096) return null;
    final raw = jsonDecode(await request.readAsString());
    if (raw is! Map) return null;
    final at = DateTime.tryParse('${raw['at']}')?.toUtc();
    return at == null ? null : (at: at, style: raw['style'] == true);
  } on FileSystemException {
    return null;
  } on FormatException {
    return null;
  }
}

Future<void> deleteQuietly(FileSystemEntity e) async {
  try {
    if (await e.exists()) await e.delete(recursive: true);
  } on FileSystemException {
    // Tried again on the next pass.
  }
}

/// The status a new request starts from. A clip ready with its frames
/// still kept, asked again for its style, keeps them: its style is
/// measured without taking them again. Any other starts afresh.
PrepareStatus askedAgain(
  PrepareStatus? before,
  String clip,
  DateTime at, {
  required bool style,
  required DateTime now,
}) {
  final keep =
      style &&
      before != null &&
      before.state == PrepareState.ready &&
      before.frames.isNotEmpty &&
      !before.isExpired(now);
  if (!keep) {
    return PrepareStatus(
      clip: clip,
      state: PrepareState.waiting,
      askedAt: at,
      styleAsked: style,
    );
  }
  return PrepareStatus(
    clip: clip,
    state: PrepareState.waiting,
    askedAt: at,
    expiresAt: before.expiresAt,
    frames: before.frames,
    sheets: before.sheets,
    speech: before.speech,
    screen: before.screen,
    styleAsked: true,
  );
}
