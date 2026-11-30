import 'dart:convert';

import 'package:mt_core/mt_core.dart';

import '../card/clip_card.dart';
import '../course/course_models.dart';
import 'artifact_store.dart';

/// **What a model made, in the sync folder**: a summary made on the
/// computer shows on the phone, and the other way round.
///
/// - a device writes in its own `results/` what it made or changed by
///   hand ([publish]), never what it took from another, so each summary is
///   in the folder once per device that worked on it;
/// - another device's is taken here ([collect]) when this one has none,
///   or when it [beats] this one's;
/// - one the user deleted is marked in [TranscriptsGone] under [goneKey],
///   so no device keeps or hands back a copy made before ([dropGone]).
///
/// What comes from another device is not trusted: its size, its shape and
/// its name are checked before it is kept.
class SyncResults {
  SyncResults({required this.folder, required this.myId, required this.local});

  final SyncFolder folder;
  final String myId;
  final ArtifactStore local;

  /// The kinds that travel: summaries, and the course guides written from
  /// them, the results both apps show.
  static final kinds = [
    ClipCard.kind,
    for (final t in CourseTemplate.values) t.kind,
  ];

  /// [id]'s name among the deletions synced, beside the transcripts' own
  /// file names; the kind before it keeps the two apart.
  static String goneKey(ArtifactId id) => '${id.kind}/${id.fileName}';

  Future<void> publish(Artifact artifact) => folder.writeResult(
    myId,
    artifact.id.kind,
    artifact.id.fileName,
    jsonEncode(artifact.toJson()),
  );

  /// Takes [id] out of this device's folder, after the user deleted it.
  Future<void> unpublish(ArtifactId id) =>
      folder.removeResult(myId, id.kind, id.fileName);

  /// **Which of two copies stays**: one edited by hand over one that was
  /// not, then the newer, then the same pick on every device for two that
  /// tie, so two devices that each made one end with the same.
  static bool beats(Artifact a, Artifact b) {
    if (a.edited != b.edited) return a.edited;
    final newer = a.createdAt.compareTo(b.createdAt);
    if (newer != 0) return newer > 0;
    return jsonEncode(a.toJson()).compareTo(jsonEncode(b.toJson())) > 0;
  }

  /// Takes what [others] made that this device lacks or holds a weaker
  /// copy of, and returns what changed here. What a model made before
  /// [aiErasedAt] (epoch milliseconds) is left, as is what the user
  /// deleted since it was made ([gone], from [TranscriptsGone.since]).
  Future<List<ArtifactId>> collect(
    Iterable<SyncDevice> others, {
    int aiErasedAt = 0,
    Map<String, int> gone = const {},
  }) async {
    final changed = <ArtifactId>[];
    for (final kind in kinds) {
      for (final device in others) {
        for (final name in await folder.resultFiles(device.id, kind)) {
          final theirs = await _read(device.id, kind, name);
          if (theirs == null) continue;
          final at = theirs.createdAt;
          if (at.millisecondsSinceEpoch <= aiErasedAt) continue;
          if (TranscriptsGone.isGone(gone, goneKey(theirs.id), at)) continue;
          final mine = await local.read(theirs.id);
          if (mine != null && !beats(theirs, mine)) continue;
          await local.write(theirs, replaceEdited: true);
          changed.add(theirs.id);
        }
      }
    }
    return changed;
  }

  /// Removes, here and from this device's folder, what the user deleted
  /// on any device since it was made, and returns what went.
  Future<List<ArtifactId>> dropGone(Map<String, int> gone) async {
    if (gone.isEmpty) return const [];
    final ids = {
      await for (final a in local.readAll())
        if (kinds.contains(a.id.kind) &&
            TranscriptsGone.isGone(gone, goneKey(a.id), a.createdAt))
          a.id,
    };
    if (ids.isEmpty) return const [];
    await local.removeWhere((a) => ids.contains(a.id));
    for (final id in ids) {
      await unpublish(id);
    }
    return ids.toList();
  }

  /// Publishes, once, what this device made before sync was turned on and
  /// no device's folder holds yet; returns how many.
  Future<int> publishMissing(Iterable<SyncDevice> others) async {
    var count = 0;
    for (final kind in kinds) {
      final held = {
        ...await folder.resultFiles(myId, kind),
        for (final d in others) ...await folder.resultFiles(d.id, kind),
      };
      await for (final a in local.readAll(kind: kind)) {
        if (held.contains(a.id.fileName)) continue;
        await publish(a);
        count++;
      }
    }
    return count;
  }

  /// After "erase everything AI made" reached this device: what it put in
  /// its folder before [erasedAt] (epoch milliseconds) goes too.
  Future<void> unpublishErased(int erasedAt) async {
    for (final kind in kinds) {
      for (final name in await folder.resultFiles(myId, kind)) {
        final mine = await _read(myId, kind, name);
        if (mine == null || mine.createdAt.millisecondsSinceEpoch <= erasedAt) {
          await folder.removeResult(myId, kind, name);
        }
      }
    }
  }

  /// Another device's file, or null for one that is too large, not a
  /// result of [kind], not named for what it holds, or not a summary.
  Future<Artifact?> _read(String deviceId, String kind, String name) async {
    if (!ArtifactStore.isFileName(name)) return null;
    final raw = await folder.readResult(deviceId, kind, name);
    if (raw == null || raw.length > ArtifactStore.largestFile) return null;
    final Artifact? a;
    try {
      a = Artifact.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
    if (a == null || a.id.kind != kind || a.id.fileName != name) return null;
    if (kind == ClipCard.kind && ClipCard.fromJson(a.data) == null) return null;
    return a;
  }
}
