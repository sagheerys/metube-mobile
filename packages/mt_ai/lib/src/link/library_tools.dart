import 'package:mt_transcripts/offline.dart';

import 'library_snapshot.dart';
import 'linked_library.dart';
import 'tool_answer.dart';

/// The read-only tools a linked assistant calls, cheapest first. Each takes
/// a clip id from the snapshot, never a path, and answers within
/// [ToolAnswer.maxChars].
///
/// The MCP layer only maps arguments and results; everything an assistant
/// can learn is decided here, which keeps it testable without a client.
class LibraryTools {
  LibraryTools(
    this.library, {
    this.launch,
    DateTime Function()? clock,
    this.waitForEmber = const Duration(seconds: 20),
  }) : clock = clock ?? _utcNow;

  final LinkedLibrary library;

  /// The time now; set by tests that look at frames' lifetime.
  final DateTime Function() clock;

  /// How long a request to prepare a clip waits for Ember to finish before
  /// answering with where it stands. Short enough for every assistant's
  /// call time limit; the assistant asks again for the rest.
  final Duration waitForEmber;

  static DateTime _utcNow() => DateTime.now().toUtc();

  /// Hands a `metube://open` address to MeTube Ember on this computer and
  /// says whether it could be started. Null where nothing can be opened,
  /// as in tests that only read.
  final Future<bool> Function(String address)? launch;

  /// Counts and names: what the library holds, before reading any of it.
  Future<ToolAnswer> overview() async {
    final snap = await library.snapshot();
    if (snap.clips.isEmpty) return ToolAnswer.emptyScope;
    Map<String, int> count(Iterable<String?> values) {
      final m = <String, int>{};
      for (final v in values) {
        if (v != null) m[v] = (m[v] ?? 0) + 1;
      }
      return m;
    }

    List<Map<String, Object>> top(Map<String, int> m, int n) => [
      for (final e
          in (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
              .take(n))
        {'name': e.key, 'clips': e.value},
    ];

    final clips = snap.clips;
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'clips': clips.length,
      'clips_with_transcript': clips
          .where((c) => c.transcripts.isNotEmpty)
          .length,
      'platforms': top(count(clips.map((c) => c.platform)), 20),
      'folders': top(count(clips.map((c) => c.folder)), 100),
      'tags': top(count(clips.expand((c) => c.tags)), 100),
      'channels': top(count(clips.map((c) => c.channel)), 50),
      'transcript_languages': top(
        count(clips.expand((c) => c.transcripts.map((t) => t.language))),
        20,
      ),
      'shared_at': snap.writtenAt.toUtc().toIso8601String(),
    });
  }

  /// Clips whose title or channel holds every word of [query], narrowed by
  /// folder, tag, channel or platform, newest first.
  Future<ToolAnswer> findClips({
    String? query,
    String? folder,
    String? tag,
    String? channel,
    String? platform,
    Object? cursor,
    int limit = 20,
  }) async {
    final snap = await library.snapshot();
    if (snap.clips.isEmpty) return ToolAnswer.emptyScope;
    final from = offsetOf(cursor);
    if (from == null) return ToolAnswer.badCursor;
    final words = query == null ? const <String>[] : SearchText.wordsOf(query);
    String fold(String? s) => s == null ? '' : SearchText.fold(s);
    bool same(String? a, String? b) => b == null || fold(a) == fold(b);
    final matches = [
      for (final c in snap.clips)
        if (same(c.folder, folder) &&
            same(c.channel, channel) &&
            same(c.platform, platform) &&
            (tag == null || c.tags.any((t) => same(t, tag))) &&
            _hasAll('${fold(c.title)} ${fold(c.channel)}', words))
          c,
    ]..sort(_newestFirst);
    return pageOf(matches.map(clipBrief).toList(), from, limit, 'clips');
  }

  /// The facts about one clip. Summaries arrive in a later version; until
  /// then the answer says so and points at the transcript.
  Future<ToolAnswer> card(String id) async {
    final clip = await library.clip(id);
    if (clip == null) return ToolAnswer.notInScope;
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      ...clipBrief(clip),
      if (clip.playlists.isNotEmpty) 'playlists': clip.playlists,
      if (clip.addedAt case final a?) 'added_at': a.toUtc().toIso8601String(),
      'summary': null,
      'summary_note':
          'This clip has no summary in MeTube. Read what was said with '
          'metube_get_transcript.',
    });
  }

  /// Plays one shared clip in MeTube Ember from [atSec]. Assistants show
  /// `metube://` links as plain text, so this is how "play it" reaches the
  /// app; the address is built here from a checked id and a number, never
  /// from what the assistant sent.
  Future<ToolAnswer> openClip(String id, {int atSec = 0}) async {
    final clip = await library.clip(id);
    if (clip == null) return ToolAnswer.notInScope;
    final end = clip.duration?.inSeconds;
    final at = atSec.clamp(0, end == null || end <= 0 ? maxOpenSec : end);
    final address = emberLink(clip, Duration(seconds: at));
    final started = await launch?.call(address) ?? false;
    if (!started) {
      return ToolAnswer.error(
        'MeTube Ember could not be started on this computer. The user can '
        'paste this address into the Run box (Windows key + R) instead: '
        '$address',
      );
    }
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'opened': clip.id,
      'title': clip.title,
      'at_sec': at,
      'result': 'MeTube Ember is opening this clip on the user\'s computer.',
    });
  }

  /// The furthest a link may start when the clip's length is unknown,
  /// matching what Ember accepts.
  static const maxOpenSec = 7 * 24 * 3600;

  static bool _hasAll(String folded, List<String> words) =>
      words.every(folded.contains);

  static int _newestFirst(SnapshotClip a, SnapshotClip b) {
    final x = a.addedAt, y = b.addedAt;
    if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
    return y.compareTo(x);
  }
}
