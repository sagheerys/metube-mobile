import 'package:mt_transcripts/mt_transcripts.dart';

import '../tags/auto_tag_store.dart';
import 'ai_bad_replies.dart';
import 'artifact_store.dart';

/// How much a model made on this device, by what the user would call it.
final class AiMadeCount {
  const AiMadeCount({
    this.summaries = 0,
    this.transcriptions = 0,
    this.translations = 0,
    this.screenTexts = 0,
    this.autoTagged = 0,
  });

  final int summaries;
  final int transcriptions;
  final int translations;
  final int screenTexts;

  /// Clips carrying a tag a model put on.
  final int autoTagged;

  int get total =>
      summaries + transcriptions + translations + screenTexts + autoTagged;
}

/// **Everything AI made, counted and erased.** The platform's subtitles and
/// the tags the user added by hand are never touched: only what a model
/// wrote. Each store is optional, as each app keeps only some of them.
final class AiMade {
  const AiMade({
    this.artifacts,
    this.transcripts,
    this.screen,
    this.badReplies,
    this.autoTags,
  });

  final ArtifactStore? artifacts;
  final TranscriptStore? transcripts;
  final ScreenTextStore? screen;

  /// The answers kept because they could not be read: the clip's words as
  /// a model wrote them, so they go with the rest. Not counted as made.
  final AiBadReplies? badReplies;

  /// The tags a model put on clips, and their list; the user's own tags
  /// are another store and never touched.
  final AutoTagStore? autoTags;

  Future<AiMadeCount> count() async {
    var heard = 0, translated = 0;
    if (transcripts case final t?) {
      await for (final x in t.readAll()) {
        if (x.source == Transcript.speech) heard++;
        if (x.source == Transcript.translation) translated++;
      }
    }
    return AiMadeCount(
      summaries: await artifacts?.readAll().length ?? 0,
      transcriptions: heard,
      translations: translated,
      screenTexts: await screen?.count() ?? 0,
      autoTagged: (await autoTags?.read())?.byClip.length ?? 0,
    );
  }

  /// Erases what a model made up to [before] (all of it when null) and
  /// says how much went. An erase that came from another device by sync
  /// carries its own time: what this device made after it stays.
  Future<AiMadeCount> erase({DateTime? before}) async {
    bool upTo(DateTime at) => before == null || !at.isAfter(before);
    var heard = 0, translated = 0;
    await badReplies?.clear();
    await transcripts?.removeWhere((t) {
      if (!t.machineMade || !upTo(t.fetchedAt)) return false;
      if (t.source == Transcript.speech) heard++;
      if (t.source == Transcript.translation) translated++;
      return true;
    });
    return AiMadeCount(
      summaries: await artifacts?.removeWhere((a) => upTo(a.createdAt)) ?? 0,
      transcriptions: heard,
      translations: translated,
      screenTexts: await screen?.clear(before: before) ?? 0,
      autoTagged: await autoTags?.deleteAll(before: before) ?? 0,
    );
  }
}
