import 'dart:convert';
import 'dart:io';

import 'transcript.dart';
import 'transcript_census.dart';

part 'transcript_parts.dart';

/// Where transcripts live: one JSON file per clip, language and source, in
/// a folder of their own.
///
/// **Files, not a database, are the record**: a search index can always be
/// rebuilt from them, and a folder of plain files is what an export copies
/// and an import restores.
///
/// **Nothing is created until the first write**, so a phone that never
/// turns the feature on never gets the folder at all.
class TranscriptStore {
  TranscriptStore(this.root);

  /// A folder the app owns, outside the cache: Android empties caches on
  /// its own, and a transcript fetched once should not have to be fetched
  /// again.
  final Directory root;

  File _file(String name) => File('${root.path}${Platform.pathSeparator}$name');

  /// A clip holds one file per language and source. The platform's text
  /// keeps the name it always had, from the clip and language alone, so a
  /// device on an older version still finds it there; what a model wrote
  /// is named from its [source] too and sits beside it, so a speech
  /// transcript never takes the place of the platform's in the same
  /// language. Public so the sync folder, and the deletions synced, name a
  /// transcript the same way on every device.
  static String nameFor(
    String canonicalUrl,
    String language, {
    String source = Transcript.captions,
  }) => Transcript.modelWrote(source)
      ? _hashName('$canonicalUrl\n$language\n$source')
      : _hashName('$canonicalUrl\n$language');

  /// The name of [t]'s own file.
  static String nameOf(Transcript t) =>
      nameFor(t.canonicalUrl, t.language, source: t.source);

  /// The names the file of [canonicalUrl] in [language] from [source] may
  /// have on disk, the current one first. For a reader outside the store
  /// that must name the file without opening the folder.
  static List<String> namesFor(
    String canonicalUrl,
    String language, {
    String source = Transcript.captions,
  }) => [
    nameFor(canonicalUrl, language, source: source),
    if (Transcript.modelWrote(source)) nameFor(canonicalUrl, language),
    _legacyNameFor(canonicalUrl),
  ];

  /// The name a clip's only file had before a clip could hold two
  /// languages. Still read, and replaced on the next write.
  static String _legacyNameFor(String canonicalUrl) => _hashName(canonicalUrl);

  /// A stable name from text that holds characters no file system accepts.
  /// What the file holds is checked on read, so the rare collision reads
  /// as "no transcript", never as another clip's.
  static String _hashName(String key) {
    // 64-bit FNV-1a. Native integers wrap at 64 bits, which is the
    // arithmetic the algorithm expects. The offset basis is built from two
    // halves, the same bits as the literal 0xcbf29ce484222325, because a
    // literal that size does not compile for the web, where the widget
    // previewer runs (the store itself is never used there).
    var hash = (0xcbf29ce4 << 32) | 0x84222325;
    for (final byte in utf8.encode(key)) {
      hash ^= byte;
      hash *= 0x100000001b3;
    }
    // Two unsigned halves: the integer itself is signed.
    String half(int v) => v.toRadixString(16).padLeft(8, '0');
    return '${half(hash >>> 32)}${half(hash & 0xFFFFFFFF)}.json';
  }

  /// The transcript of [canonicalUrl] in [language] from [source]. With no
  /// source, the first of [Transcript.sources] there is one from: the
  /// platform's text whenever it is kept.
  Future<Transcript?> read(
    String canonicalUrl,
    String language, {
    String? source,
  }) async {
    for (final from in [?source, if (source == null) ...Transcript.sources]) {
      if (await _readOne(canonicalUrl, language, from) case final t?) return t;
    }
    return null;
  }

  /// Every source kept for [canonicalUrl] in [language], in the order of
  /// [Transcript.sources].
  Future<List<Transcript>> readLanguage(
    String canonicalUrl,
    String language,
  ) async => [
    for (final from in Transcript.sources)
      ?await _readOne(canonicalUrl, language, from),
  ];

  /// A transcript written before a model's text had a name of its own sits
  /// under the platform's, and is still read from there.
  Future<Transcript?> _readOne(String url, String language, String from) async {
    for (final name in namesFor(url, language, source: from)) {
      final file = _file(name);
      if (!await file.exists()) continue;
      final t = _decode(await file.readAsString());
      if (t != null &&
          t.canonicalUrl == url &&
          t.language == language &&
          Transcript.sameSource(t.source, from)) {
        return t;
      }
    }
    return null;
  }

  /// Whether [name] is one [nameFor] could have made. A name read from
  /// another device's sync file is checked with it before it is joined to
  /// a path: one such as `../x` must not reach outside the folder.
  static bool isName(String name) => _name.hasMatch(name);

  static final _name = RegExp(r'^[0-9a-f]{16}\.json$');

  /// The transcript kept in the file [name], or null; null for a name
  /// [isName] refuses.
  Future<Transcript?> readNamed(String name) async {
    if (!isName(name)) return null;
    final file = _file(name);
    return await file.exists() ? _decode(await file.readAsString()) : null;
  }

  /// Deletes the file [name]; nothing for a name [isName] refuses.
  Future<void> removeNamed(String name) async {
    if (!isName(name)) return;
    final file = _file(name);
    if (await file.exists()) await file.delete();
  }

  /// Every language kept for one clip.
  Future<List<Transcript>> readFor(String canonicalUrl) async => [
    await for (final t in readAll())
      if (t.canonicalUrl == canonicalUrl) t,
  ];

  /// Written to a temporary file and renamed, so a crash mid-write leaves
  /// the previous transcript whole rather than half of a new one.
  Future<void> write(Transcript transcript) async {
    await root.create(recursive: true);
    final file = _file(nameOf(transcript));
    await _makeRoom(file, transcript);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(transcript.toJson()), flush: true);
    await temp.rename(file.path);
    // The same transcript under a name it had before would now be read
    // twice.
    for (final name in _olderNames(transcript)) {
      final older = _file(name);
      if (!await older.exists()) continue;
      final old = _decode(await older.readAsString());
      if (old != null && _same(old, transcript)) await older.delete();
    }
  }

  /// A model's text written before it had a name of its own sits where the
  /// platform's text goes; it moves to its own name rather than be written
  /// over.
  Future<void> _makeRoom(File file, Transcript incoming) async {
    if (incoming.machineMade || !await file.exists()) return;
    final there = _decode(await file.readAsString());
    if (there == null || !there.machineMade) return;
    final own = _file(nameOf(there));
    if (await own.exists()) return;
    await file.rename(own.path);
  }

  static bool _same(Transcript a, Transcript b) =>
      a.canonicalUrl == b.canonicalUrl &&
      a.language == b.language &&
      Transcript.sameSource(a.source, b.source);

  /// Removes every language kept for one clip, and any translation of it
  /// still under way.
  Future<void> remove(String canonicalUrl) async {
    if (!await root.exists()) return;
    await for (final entry in root.list()) {
      if (entry is! File || !_heldHere(entry)) continue;
      final transcript = _decode(await entry.readAsString());
      if (transcript?.canonicalUrl == canonicalUrl) await entry.delete();
    }
  }

  /// Removes every transcript [test] picks, whatever its clip and
  /// language, and says how many went.
  /// A translation still under way is removed with them, uncounted: it
  /// was never shown as a transcript.
  Future<int> removeWhere(bool Function(Transcript t) test) async {
    if (!await root.exists()) return 0;
    var count = 0;
    await for (final entry in root.list()) {
      if (entry is! File || !_heldHere(entry)) continue;
      final transcript = _decode(await entry.readAsString());
      if (transcript != null && test(transcript)) {
        await entry.delete();
        if (!entry.path.endsWith(_part)) count++;
      }
    }
    return count;
  }

  static const _part = '.part';

  bool _heldHere(File f) => f.path.endsWith('.json') || f.path.endsWith(_part);

  Future<bool> has(String canonicalUrl) async =>
      (await readFor(canonicalUrl)).isNotEmpty;

  /// Every readable transcript. A file this code cannot read (a newer
  /// format, a broken write) is skipped, not fatal.
  ///
  /// A file under the old one-per-clip name is dropped once the same clip
  /// and language exist under the new name: [write] only clears one that
  /// was labelled exactly as the new one, and the first version's labels
  /// were not always the language asked for.
  Stream<Transcript> readAll() => _readAll().map((kept) => kept.$1);

  /// Every readable transcript with its file's size, words dropped: for the
  /// page that counts them, which holds hundreds at once.
  Stream<TranscriptEntry> entries() =>
      _readAll().map((kept) => TranscriptEntry.of(kept.$1, kept.$2));

  Stream<(Transcript, int)> _readAll() async* {
    if (!await root.exists()) return;
    // Listed before reading: a file moved to its own name below must not
    // be met a second time under it.
    final listed = await root.list().toList();
    for (final entry in listed) {
      if (entry is! File || !entry.path.endsWith('.json')) continue;
      if (!await entry.exists()) continue;
      final transcript = _decode(await entry.readAsString());
      if (transcript == null) continue;
      final name = entry.uri.pathSegments.last;
      // A name this transcript never had is a collision of the short
      // names, and is left alone.
      if (name == nameOf(transcript) ||
          !_olderNames(transcript).contains(name)) {
        yield (transcript, await entry.length());
        continue;
      }
      final own = _file(nameOf(transcript));
      if (await own.exists()) {
        await entry.delete();
        continue;
      }
      // What a model wrote before it had a name of its own takes it now,
      // so the deletions synced, which go by that name, reach it.
      await entry.rename(own.path);
      yield (transcript, await own.length());
    }
  }

  /// The names [t] may have had before its own.
  Iterable<String> _olderNames(Transcript t) =>
      namesFor(t.canonicalUrl, t.language, source: t.source).skip(1);

  /// The folder's size, for the settings line that tells the user what
  /// the feature costs in space.
  Future<int> sizeBytes() async {
    if (!await root.exists()) return 0;
    var total = 0;
    await for (final entry in root.list()) {
      if (entry is File) total += await entry.length();
    }
    return total;
  }

  /// Removes every transcript and the folder with them.
  Future<void> clear() async {
    if (await root.exists()) await root.delete(recursive: true);
  }

  static Transcript? _decode(String raw) {
    try {
      return Transcript.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }
}
