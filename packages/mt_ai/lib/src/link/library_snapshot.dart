import 'dart:convert';

/// One transcript a linked clip has, named by its file in the transcripts
/// folder.
///
/// The file name, not the clip's link, is what the companion opens: a clip
/// kept only on the server has a server address for a key, and that
/// address must never reach the snapshot.
class SnapshotTranscript {
  const SnapshotTranscript({
    required this.language,
    required this.source,
    required this.file,
  });

  final String language;

  /// Where the words came from (`captions` for the platform's subtitles).
  final String source;

  /// A bare file name from the transcripts folder, checked against
  /// [isTranscriptFile] on every read.
  final String file;

  Map<String, Object> toJson() => {
    'lang': language,
    'source': source,
    'file': file,
  };

  static SnapshotTranscript? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final lang = raw['lang'], source = raw['source'], file = raw['file'];
    if (lang is! String || source is! String || file is! String) return null;
    if (!isTranscriptFile(file) || lang.length > 16 || source.length > 32) {
      return null;
    }
    return SnapshotTranscript(language: lang, source: source, file: file);
  }

  /// Sixteen hex digits and `.json`: the only names the transcript store
  /// writes. Anything else (a path, `..`, a drive letter) is refused.
  static bool isTranscriptFile(String name) => _fileName.hasMatch(name);
  static final _fileName = RegExp(r'^[0-9a-f]{16}\.json$');
}

/// A clip as the linked assistant may see it.
class SnapshotClip {
  const SnapshotClip({
    required this.id,
    required this.title,
    required this.platform,
    this.url,
    this.channel,
    this.folder,
    this.duration,
    this.addedAt,
    this.tags = const [],
    this.playlists = const [],
    this.transcripts = const [],
    this.screen,
    this.card,
    this.localFile,
  });

  /// Opaque and stable, see `clipIdFor`; the only handle a tool accepts.
  final String id;
  final String title;
  final String platform;

  /// The public page of the clip, or null when it has none (a file kept
  /// only on the server).
  final String? url;
  final String? channel;
  final String? folder;
  final Duration? duration;
  final DateTime? addedAt;
  final List<String> tags;
  final List<String> playlists;
  final List<SnapshotTranscript> transcripts;

  /// The file in `ai/screen` holding the text read off the clip's screen,
  /// when it was read; checked like a transcript's name on every read.
  final String? screen;

  /// The file in `ai/results/card` holding the clip's card in the language
  /// summaries are shown in, when it has one; checked like a transcript's
  /// name on every read.
  final String? card;

  /// The clip's copy on this computer, for an assistant with a terminal to
  /// work on instead of fetching the clip from the internet.
  final String? localFile;

  /// A full path to a video or sound file and nothing else: the snapshot
  /// sits in a folder any program can write to, and a path to any other
  /// kind of file is never handed on.
  static bool isMediaPath(String path) =>
      path.length <= 1024 &&
      !path.contains('\u0000') &&
      (path.startsWith('/') || _drive.hasMatch(path)) &&
      _media.hasMatch(path.toLowerCase());

  static final _drive = RegExp(r'^[A-Za-z]:[\\/]');
  static final _media = RegExp(
    r'\.(mp4|m4v|webm|mkv|mov|avi|m4a|mp3|opus|ogg|oga|flac|wav|aac)$',
  );

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    'platform': platform,
    'url': ?url,
    'channel': ?channel,
    'folder': ?folder,
    if (duration case final d?) 'durationSec': d.inSeconds,
    if (addedAt case final a?) 'addedAt': a.toUtc().toIso8601String(),
    if (tags.isNotEmpty) 'tags': tags,
    if (playlists.isNotEmpty) 'playlists': playlists,
    if (transcripts.isNotEmpty)
      'transcripts': [for (final t in transcripts) t.toJson()],
    'screen': ?screen,
    'card': ?card,
    'localFile': ?localFile,
  };

  static SnapshotClip? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'], title = raw['title'], platform = raw['platform'];
    if (id is! String || !isClipId(id)) return null;
    if (title is! String || platform is! String) return null;
    final seconds = raw['durationSec'];
    return SnapshotClip(
      id: id,
      title: _clip(title),
      platform: _clip(platform, 32),
      url: _text(raw['url'], 2048),
      channel: _text(raw['channel']),
      folder: _text(raw['folder']),
      duration: seconds is int && seconds >= 0
          ? Duration(seconds: seconds)
          : null,
      addedAt: DateTime.tryParse('${raw['addedAt']}'),
      tags: _strings(raw['tags']),
      playlists: _strings(raw['playlists']),
      transcripts: [
        if (raw['transcripts'] case final List list)
          for (final t in list.take(_maxTranscripts))
            ?SnapshotTranscript.fromJson(t),
      ],
      screen: switch (raw['screen']) {
        final String f when SnapshotTranscript.isTranscriptFile(f) => f,
        _ => null,
      },
      card: switch (raw['card']) {
        final String f when SnapshotTranscript.isTranscriptFile(f) => f,
        _ => null,
      },
      localFile: switch (raw['localFile']) {
        final String f when isMediaPath(f) => f,
        _ => null,
      },
    );
  }

  /// `c_` and sixteen hex digits.
  static bool isClipId(String id) => _clipId.hasMatch(id);
  static final _clipId = RegExp(r'^c_[0-9a-f]{16}$');

  static const _maxText = 512;
  static const _maxList = 64;
  static const _maxTranscripts = 16;

  static String _clip(String s, [int max = _maxText]) =>
      s.length <= max ? s : s.substring(0, max);

  static String? _text(Object? v, [int max = _maxText]) =>
      v is String && v.isNotEmpty ? _clip(v, max) : null;

  static List<String> _strings(Object? v) => [
    if (v is List)
      for (final s in v.take(_maxList))
        if (s is String && s.isNotEmpty) _clip(s, 128),
  ];
}

final _language = RegExp(r'^[a-z]{2,3}(-[A-Za-z0-9]{2,8})?$');

/// What Ember writes for the companion: the clips in the link scope and
/// nothing else — no server address, no paths, no settings, no history.
class LibrarySnapshot {
  LibrarySnapshot({
    required this.writtenAt,
    required List<SnapshotClip> clips,
    this.prepare = false,
    this.save = false,
    this.point = false,
    this.summaryLanguage,
  }) : clips = List.unmodifiable(clips),
       _byId = {for (final c in clips) c.id: c};

  static const schema = 1;

  /// Larger than any real library; past it the file is not a snapshot.
  static const maxClips = 200000;

  final DateTime writtenAt;
  final List<SnapshotClip> clips;
  final Map<String, SnapshotClip> _byId;

  /// Whether the user lets the assistant ask for clips to be prepared, so
  /// the companion can say so at once. Ember checks it again before doing
  /// anything: a request can be written by any program on the computer.
  final bool prepare;

  /// Whether the user lets the assistant ask to save tags and playlists.
  /// The companion lists the saving tools only then; Ember checks it again
  /// before showing a request.
  final bool save;

  /// Whether the user lets the assistant point at clips in Ember's
  /// library, so the companion can say at once when it may not. Ember
  /// checks its own switch again before showing anything.
  final bool point;

  /// The language MeTube shows summaries in, the app's own: the one an
  /// assistant writes a summary in for it to show.
  final String? summaryLanguage;

  SnapshotClip? clip(String id) => _byId[id];

  String encode() => jsonEncode({
    'schema': schema,
    'writtenAt': writtenAt.toUtc().toIso8601String(),
    if (prepare) 'prepare': true,
    if (save) 'save': true,
    if (point) 'point': true,
    'summaryLanguage': ?summaryLanguage,
    'clips': [for (final c in clips) c.toJson()],
  });

  /// Null for anything that is not a snapshot this version can read: bad
  /// JSON, a newer schema, or a list too long to be a library. Each bad
  /// clip is skipped rather than failing the whole file.
  static LibrarySnapshot? decode(String text) {
    final Object? raw;
    try {
      raw = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (raw is! Map) return null;
    final version = raw['schema'], list = raw['clips'];
    if (version is! int || version > schema || list is! List) return null;
    if (list.length > maxClips) return null;
    final written = DateTime.tryParse('${raw['writtenAt']}');
    if (written == null) return null;
    final seen = <String>{};
    return LibrarySnapshot(
      writtenAt: written,
      prepare: raw['prepare'] == true,
      save: raw['save'] == true,
      point: raw['point'] == true,
      summaryLanguage: switch (raw['summaryLanguage']) {
        final String l when _language.hasMatch(l) => l,
        _ => null,
      },
      clips: [
        for (final c in list)
          if (SnapshotClip.fromJson(c) case final clip?)
            if (seen.add(clip.id)) clip,
      ],
    );
  }
}
