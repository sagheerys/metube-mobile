import 'dart:convert';

import 'package:mt_core/mt_core.dart';

import 'transcript.dart';
import 'transcript_store.dart';

/// **Transcripts in the sync folder**, the largest thing in it, so each one
/// is kept **once**:
///
/// - a device writes in its own `transcripts/` only what **it** fetched
///   ([publish]); what it read from another device is kept for reading and
///   search, never written out again, or four devices would hold four
///   copies of every transcript;
/// - what another device has and this one lacks is added here ([collect]),
///   and a transcript already here is never replaced;
/// - forgetting a device moves the transcripts only it held into this
///   device's folder first ([adopt]), so none is lost with it.
///
/// Files are named as [TranscriptStore] names them, one per clip, language
/// and source, so the same transcript is the same file on every device.
/// A device on an older version, which names a file from the clip and
/// language alone, takes one only when it keeps nothing in that language,
/// so what a model wrote never replaces its platform text.
class SyncTranscripts {
  SyncTranscripts({required this.folder, required this.myId, this.local});

  final SyncFolder folder;
  final String myId;

  /// This device's own transcripts, the ones the app reads; null when it
  /// keeps none, and then only [publish] and [adopt] have work to do.
  final TranscriptStore? local;

  static String _name(Transcript t) => TranscriptStore.nameOf(t);

  /// Puts a transcript this device fetched where the others will find it.
  Future<void> publish(Transcript transcript) => folder.writeTranscript(
    myId,
    _name(transcript),
    jsonEncode(transcript.toJson()),
  );

  /// Takes a transcript the user deleted out of this device's folder, so a
  /// device that has not collected it yet never does. A copy another
  /// device already collected stays there.
  Future<void> unpublish(Transcript transcript) =>
      folder.removeTranscript(myId, _name(transcript));

  /// Adds what [others] hold and this device lacks, and returns what was
  /// added, for the search index.
  ///
  /// What a model wrote before [aiErasedAt] (epoch milliseconds) is left
  /// where it is: the user erased it, and a device that has not caught up
  /// yet must not hand it back.
  ///
  /// Nor is what the user deleted on any device since it was fetched
  /// ([gone], from [TranscriptsGone.since]).
  Future<List<Transcript>> collect(
    Iterable<SyncDevice> others, {
    int aiErasedAt = 0,
    Map<String, int> gone = const {},
  }) async {
    final local = this.local;
    if (local == null) return const [];
    final added = <Transcript>[];
    final seen = <String>{};
    for (final device in others) {
      for (final name in await folder.transcriptFiles(device.id)) {
        if (!seen.add(name)) continue;
        final transcript = await _read(device.id, name);
        if (transcript == null || erased(transcript, aiErasedAt)) continue;
        // By its own name too: a device that held it before a model's text
        // had a name of its own may still hold a copy under the other.
        if (TranscriptsGone.isGone(gone, name, transcript.fetchedAt) ||
            TranscriptsGone.isGone(
              gone,
              _name(transcript),
              transcript.fetchedAt,
            )) {
          continue;
        }
        if (await local.read(
              transcript.canonicalUrl,
              transcript.language,
              source: transcript.source,
            ) !=
            null) {
          continue;
        }
        await local.write(transcript);
        added.add(transcript);
      }
    }
    return added;
  }

  /// Whether [t] was made by a model before the erase at [aiErasedAt].
  static bool erased(Transcript t, int aiErasedAt) =>
      t.machineMade && t.fetchedAt.millisecondsSinceEpoch <= aiErasedAt;

  /// Takes out of this device's own folder what a model wrote before
  /// [aiErasedAt], so the folder holds what this device holds. Returns how
  /// many went.
  Future<int> unpublishErased(int aiErasedAt) async {
    var count = 0;
    for (final name in await folder.transcriptFiles(myId)) {
      final t = await _read(myId, name);
      if (t != null && erased(t, aiErasedAt)) {
        await folder.removeTranscript(myId, name);
        count++;
      }
    }
    return count;
  }

  /// **What the user deleted on any device** ([gone], from
  /// [TranscriptsGone.since]): this device's copy fetched before then
  /// goes, and so does the one in its own folder, so a device yet to
  /// collect it never does. Returns the copies removed here, for the
  /// search index. A name that is not a transcript's is passed over: it
  /// came from another device's file.
  Future<List<Transcript>> dropGone(Map<String, int> gone) async {
    final dropped = <Transcript>[];
    for (final MapEntry(key: name, value: at) in gone.entries) {
      if (!TranscriptStore.isName(name)) continue;
      bool before(Transcript t) => t.fetchedAt.millisecondsSinceEpoch <= at;
      if (await _read(myId, name) case final t? when before(t)) {
        await folder.removeTranscript(myId, name);
      }
      final local = this.local;
      if (local == null) continue;
      if (await local.readNamed(name) case final t? when before(t)) {
        await local.removeNamed(name);
        dropped.add(t);
      }
    }
    return dropped;
  }

  /// Publishes, once, the transcripts this device had before sync was
  /// turned on and no device's folder holds yet; returns how many.
  Future<int> publishMissing(Iterable<SyncDevice> others) async {
    final local = this.local;
    if (local == null) return 0;
    final held = {
      for (final id in [myId, for (final d in others) d.id])
        ...await folder.transcriptFiles(id),
    };
    var count = 0;
    await for (final transcript in local.readAll()) {
      if (held.contains(_name(transcript))) continue;
      await publish(transcript);
      count++;
    }
    return count;
  }

  /// **"Forget this device"**: the transcripts in [deviceId]'s folder that
  /// this device's folder lacks move here, then its folder is removed.
  Future<void> adopt(String deviceId) async {
    final mine = (await folder.transcriptFiles(myId)).toSet();
    for (final name in await folder.transcriptFiles(deviceId)) {
      if (mine.contains(name)) continue;
      final text = await folder.readTranscript(deviceId, name);
      if (text != null) await folder.writeTranscript(myId, name, text);
    }
    await folder.removeDevice(deviceId);
  }

  Future<Transcript?> _read(String deviceId, String name) async {
    final text = await folder.readTranscript(deviceId, name);
    if (text == null) return null;
    try {
      return Transcript.fromJson(jsonDecode(text));
    } on FormatException {
      return null;
    }
  }
}
