import 'dart:convert';
import 'dart:io';

import 'package:mt_transcripts/offline.dart';

import '../card/clip_card.dart';
import 'library_snapshot.dart';

/// Why the library cannot be read right now, in words an assistant can pass
/// on to the user.
class LinkUnavailable implements Exception {
  const LinkUnavailable(this.message);
  final String message;
  @override
  String toString() => message;
}

/// A clip's card as the companion reads it from Ember's results folder:
/// what it says, and who wrote it.
class LinkedCard {
  const LinkedCard({
    required this.card,
    required this.language,
    required this.model,
    required this.madeAt,
    this.edited = false,
    this.assistant,
  });

  final ClipCard card;
  final String language;

  /// The model that wrote it, or the assistant's name for one it saved.
  final String model;
  final DateTime madeAt;

  /// Changed by the user by hand: nothing written by a model or an
  /// assistant replaces it.
  final bool edited;

  /// The linked assistant that wrote it, when one did.
  final String? assistant;
}

/// The library as the companion sees it: the snapshot Ember wrote, and the
/// transcripts of the clips in it — opened by the file names the snapshot
/// lists, never by listing the folder. A clip outside the link scope is not
/// in the snapshot, so there is no way to reach its words.
class LinkedLibrary {
  LinkedLibrary(this.dataDir);

  /// Ember's data folder (`%APPDATA%\MeTube Ember`).
  final Directory dataDir;

  static const snapshotName = 'library.json';

  /// Past these sizes a file is not what Ember writes, and reading it
  /// whole could stall the assistant.
  static const maxSnapshotBytes = 64 * 1024 * 1024;
  static const maxTranscriptBytes = 16 * 1024 * 1024;

  File get snapshotFile => File(_join([dataDir.path, 'link', snapshotName]));

  Directory get _transcripts => Directory(_join([dataDir.path, 'transcripts']));

  Directory get _screen => Directory(_join([dataDir.path, 'ai', 'screen']));

  Directory get _cards =>
      Directory(_join([dataDir.path, 'ai', 'results', 'card']));

  /// Larger than any card; the results store refuses the same.
  static const maxCardBytes = 2 * 1024 * 1024;

  LibrarySnapshot? _snapshot;
  DateTime? _snapshotStamp;
  TranscriptIndex? _index;
  Map<String, String> _idByUrl = const {};

  /// The current snapshot, read again when Ember has rewritten it, so a
  /// scope changed while the assistant is open takes effect on the next
  /// call.
  Future<LibrarySnapshot> snapshot() async {
    final file = snapshotFile;
    final FileStat stat;
    try {
      stat = await file.stat();
    } on FileSystemException {
      throw _noSnapshot;
    }
    if (stat.type != FileSystemEntityType.file) throw _noSnapshot;
    if (_snapshot != null && stat.modified == _snapshotStamp) {
      return _snapshot!;
    }
    if (stat.size > maxSnapshotBytes) throw _badSnapshot;
    final String text;
    try {
      text = await file.readAsString();
    } on FileSystemException {
      throw _noSnapshot;
    }
    final decoded = LibrarySnapshot.decode(text);
    if (decoded == null) throw _badSnapshot;
    _snapshot = decoded;
    _snapshotStamp = stat.modified;
    _index = null;
    return decoded;
  }

  /// The clip with [id], or null when it is not in the link scope — the
  /// same answer for a clip that does not exist, so nothing is revealed.
  Future<SnapshotClip?> clip(String id) async {
    if (!SnapshotClip.isClipId(id)) return null;
    return (await snapshot()).clip(id);
  }

  /// Every transcript of [clip] that can be read, platform text first.
  Future<List<Transcript>> transcriptsOf(SnapshotClip clip) async {
    final found = <Transcript>[];
    for (final entry in clip.transcripts) {
      final t = await _read(entry);
      if (t != null && !t.isEmpty) found.add(t);
    }
    return found;
  }

  /// The text read off [clip]'s screen, when its screen was read. Opened
  /// by the name the snapshot lists, like a transcript.
  Future<ScreenText?> screenTextOf(SnapshotClip clip) async {
    final name = clip.screen;
    if (name == null || !SnapshotTranscript.isTranscriptFile(name)) {
      return null;
    }
    final file = File(_join([_screen.path, name]));
    try {
      if (await file.length() > maxTranscriptBytes) return null;
      return ScreenText.fromJson(jsonDecode(await file.readAsString()));
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// [clip]'s card, when it has one in the language summaries are shown
  /// in. Opened by the name the snapshot lists, like a transcript, and read
  /// field by field: the companion does not load the results store, which
  /// lives beside the server client.
  Future<LinkedCard?> cardOf(SnapshotClip clip) async {
    final name = clip.card;
    if (name == null || !SnapshotTranscript.isTranscriptFile(name)) {
      return null;
    }
    final file = File(_join([_cards.path, name]));
    try {
      if (await file.length() > maxCardBytes) return null;
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map || raw['kind'] != ClipCard.kind) return null;
      final schema = raw['schema'], data = raw['data'], model = raw['model'];
      final language = raw['language'];
      final made = DateTime.tryParse('${raw['createdAt']}');
      if (schema is! int || schema > 1 || data is! Map || made == null) {
        return null;
      }
      if (model is! String || language is! String) return null;
      final card = ClipCard.fromJson(data.cast<String, Object?>());
      if (card == null) return null;
      final who = raw['assistant'];
      return LinkedCard(
        card: card,
        language: language,
        model: model,
        madeAt: made,
        edited: raw['edited'] == true,
        assistant: who is String && who.isNotEmpty ? who : null,
      );
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// The search over what was said in the clips in scope, built on the
  /// first search and again whenever the snapshot changes.
  Future<TranscriptIndex> index() async {
    final snap = await snapshot();
    if (_index case final built?) return built;
    final index = TranscriptIndex();
    final idByUrl = <String, String>{};
    for (final clip in snap.clips) {
      for (final t in await transcriptsOf(clip)) {
        // Two clips with one key cannot both be searched; the first wins.
        if (idByUrl.putIfAbsent(t.canonicalUrl, () => clip.id) != clip.id) {
          continue;
        }
        index.add(t);
      }
    }
    _idByUrl = idByUrl;
    return _index = index;
  }

  /// The clip a search hit belongs to.
  String? idForTranscriptKey(String canonicalUrl) => _idByUrl[canonicalUrl];

  Future<Transcript?> _read(SnapshotTranscript entry) async {
    // Checked again here, not only when the snapshot was read: this is the
    // one place a name becomes a path.
    if (!SnapshotTranscript.isTranscriptFile(entry.file)) return null;
    final file = File(_join([_transcripts.path, entry.file]));
    try {
      if (await file.length() > maxTranscriptBytes) return null;
      final t = Transcript.fromJson(jsonDecode(await file.readAsString()));
      if (t == null || t.language != Transcript.baseLanguage(entry.language)) {
        return null;
      }
      return t;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  static String _join(List<String> parts) => parts.join(Platform.pathSeparator);

  static const _noSnapshot = LinkUnavailable(
    'MeTube Ember has not shared a library yet. Open MeTube Ember, turn on '
    'Settings › AI › Link an assistant (MCP), and choose what to share.',
  );

  static const _badSnapshot = LinkUnavailable(
    'The library MeTube Ember shared cannot be read by this version. '
    'Update MeTube Ember, then open it once.',
  );
}
