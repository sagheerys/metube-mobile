import 'dart:convert';
import 'dart:io';

import 'transcript_store.dart';

/// One line read off the screen, from the second it first showed.
class ScreenLine {
  const ScreenLine(this.at, this.text);

  final Duration at;
  final String text;

  List<Object> toJson() => [at.inMilliseconds, text];

  static ScreenLine? fromJson(Object? raw) => switch (raw) {
    [final int at, final String text] => ScreenLine(
      Duration(milliseconds: at),
      text,
    ),
    _ => null,
  };
}

/// What was written on a clip's screen: slides, commands, titles and
/// addresses, read on the computer from frames of the clip.
///
/// Kept apart from transcripts on purpose. It is what was shown, not what
/// was said, so it is never offered as subtitles nor mixed into the
/// choice between a clip's transcripts.
class ScreenText {
  const ScreenText({
    required this.canonicalUrl,
    required this.readAt,
    required this.lines,
    this.by,
  });

  /// The format written by this code. A reader meeting a higher number
  /// skips the file rather than misreading it.
  static const schema = 1;

  final String canonicalUrl;
  final DateTime readAt;

  /// In time order, each line once for as long as it stays on screen.
  final List<ScreenLine> lines;

  /// The provider that read the frames, such as `Gemini`, when one did;
  /// null when the device read them itself. Optional in the file, so an
  /// older app reads the rest unchanged.
  final String? by;

  bool get isEmpty => lines.isEmpty;

  Map<String, Object> toJson() => {
    'schema': schema,
    'url': canonicalUrl,
    'readAt': readAt.toUtc().toIso8601String(),
    'lines': [for (final l in lines) l.toJson()],
    'by': ?by,
  };

  /// Null for anything that is not screen text this code can read.
  static ScreenText? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final version = raw['schema'];
    if (version is! int || version > schema) return null;
    final url = raw['url'], list = raw['lines'];
    final at = DateTime.tryParse('${raw['readAt']}');
    if (url is! String || list is! List || at == null) return null;
    return ScreenText(
      canonicalUrl: url,
      readAt: at,
      lines: [for (final l in list) ?ScreenLine.fromJson(l)],
      by: switch (raw['by']) {
        final String b when b.isNotEmpty && b.length <= 40 => b,
        _ => null,
      },
    );
  }
}

/// Where screen text lives: one JSON file per clip, in its own folder
/// beside the transcripts. Nothing is created until the first write.
class ScreenTextStore {
  ScreenTextStore(this.root);

  final Directory root;

  File _file(String canonicalUrl) => File(
    '${root.path}${Platform.pathSeparator}'
    '${TranscriptStore.nameFor(canonicalUrl, 'screen')}',
  );

  Future<ScreenText?> read(String canonicalUrl) async {
    final file = _file(canonicalUrl);
    if (!await file.exists()) return null;
    try {
      final text = ScreenText.fromJson(jsonDecode(await file.readAsString()));
      // A name shared by another clip reads as none, never as theirs.
      return text?.canonicalUrl == canonicalUrl ? text : null;
    } on FormatException {
      return null;
    }
  }

  /// Written to a temporary file and renamed, so a crash mid-write leaves
  /// the previous reading whole.
  Future<void> write(ScreenText text) async {
    await root.create(recursive: true);
    final file = _file(text.canonicalUrl);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(text.toJson()), flush: true);
    await temp.rename(file.path);
  }

  Future<void> remove(String canonicalUrl) async {
    final file = _file(canonicalUrl);
    if (await file.exists()) await file.delete();
  }

  /// How many clips have their screen read.
  Future<int> count() async => (await _files()).length;

  /// Removes every reading, or every one read before [before], and says
  /// how many went.
  Future<int> clear({DateTime? before}) async {
    var count = 0;
    for (final f in await _files()) {
      if (before != null) {
        try {
          final t = ScreenText.fromJson(jsonDecode(await f.readAsString()));
          if (t != null && t.readAt.isAfter(before)) continue;
        } on FormatException {
          // Unreadable is not worth keeping.
        }
      }
      await f.delete();
      count++;
    }
    return count;
  }

  Future<List<File>> _files() async => [
    if (await root.exists())
      await for (final e in root.list())
        if (e is File && e.path.endsWith('.json')) e,
  ];
}
