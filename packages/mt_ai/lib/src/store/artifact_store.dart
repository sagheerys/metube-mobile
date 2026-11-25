import 'dart:convert';
import 'dart:io';

import 'package:mt_transcripts/mt_transcripts.dart';

/// Which result: its kind (`card`, `screen`, …), the clip, the language.
/// Two results with one identity never both exist; a new one replaces the
/// old once it has succeeded.
final class ArtifactId {
  ArtifactId(this.kind, this.canonicalUrl, this.language) {
    if (!_kindName.hasMatch(kind)) throw ArgumentError.value(kind, 'kind');
  }

  final String kind;
  final String canonicalUrl;
  final String language;

  /// The file name, shared with the transcript store's naming.
  String get fileName => TranscriptStore.nameFor(canonicalUrl, language);

  @override
  bool operator ==(Object other) =>
      other is ArtifactId &&
      other.kind == kind &&
      other.canonicalUrl == canonicalUrl &&
      other.language == language;

  @override
  int get hashCode => Object.hash(kind, canonicalUrl, language);

  @override
  String toString() => 'ArtifactId($kind, $language)';
}

/// A kind is a folder name, so it is plain lower-case letters: nothing in
/// it can climb out of the store.
final RegExp _kindName = RegExp(r'^[a-z]{1,24}$');

/// One result a model produced, as kept on disk.
final class Artifact {
  const Artifact({
    required this.id,
    required this.model,
    required this.createdAt,
    required this.data,
    this.edited = false,
    this.textPrint,
    this.promptVersion = 1,
    this.assistant,
  });

  /// The format written by this code; a reader meeting a higher one skips
  /// the file instead of misreading it.
  static const schema = 1;

  final ArtifactId id;

  /// The model that answered, shown beside the result.
  final String model;
  final DateTime createdAt;

  /// The user changed it by hand: no model writes over it unasked.
  final bool edited;

  /// A print of the text it was made from, so a result made from a text
  /// that has since been replaced can say so.
  final String? textPrint;

  /// The version of the instructions that produced it.
  final int promptVersion;

  /// The linked assistant that wrote it, by the name the user knows it by,
  /// when the user accepted one it asked to save; null for the provider's.
  /// Shown with the result, so it is never taken for the provider's work.
  final String? assistant;
  final Map<String, Object?> data;

  Map<String, Object?> toJson() => {
    'schema': schema,
    'kind': id.kind,
    'canonicalUrl': id.canonicalUrl,
    'language': id.language,
    'model': model,
    'createdAt': createdAt.toUtc().toIso8601String(),
    if (edited) 'edited': true,
    'textPrint': ?textPrint,
    'promptVersion': promptVersion,
    'assistant': ?assistant,
    'data': data,
  };

  static Artifact? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final s = raw['schema'], kind = raw['kind'], url = raw['canonicalUrl'];
    final lang = raw['language'], model = raw['model'], data = raw['data'];
    final at = DateTime.tryParse('${raw['createdAt']}');
    if (s is! int || s > schema || kind is! String || url is! String) {
      return null;
    }
    if (lang is! String || model is! String || data is! Map || at == null) {
      return null;
    }
    if (!_kindName.hasMatch(kind)) return null;
    return Artifact(
      id: ArtifactId(kind, url, lang),
      model: model,
      createdAt: at,
      data: data.cast<String, Object?>(),
      edited: raw['edited'] == true,
      textPrint: raw['textPrint'] is String ? raw['textPrint'] as String : null,
      promptVersion: raw['promptVersion'] is int
          ? raw['promptVersion'] as int
          : 1,
      assistant: switch (raw['assistant']) {
        // It may come through the sync folder: a name, not a page of text.
        final String a when a.isNotEmpty && a.length <= 40 => a,
        _ => null,
      },
    );
  }
}

/// A result the user edited stands in the way of a new one.
final class ArtifactEditedError implements Exception {
  const ArtifactEditedError(this.id);
  final ArtifactId id;
}

/// A file larger than this is not a result; it may have come through the
/// sync folder from anywhere, so it is not read at all.
const _largest = 2 * 1024 * 1024;

/// What the models produced, one file per result, in a folder per kind.
///
/// **Files are the record**, as with transcripts: an index can be rebuilt
/// from them. A write goes to a temporary file first and is then renamed,
/// so a full disk or a crash leaves the old result whole. A replaced result
/// is kept once as the previous version, so a paid result is never lost to
/// one tap, and the reply each result was read from is kept beside it.
///
/// **Nothing is created until the first write.** A file that cannot be
/// read (damaged, too new, a copy a sync program made) counts as missing.
final class ArtifactStore {
  ArtifactStore(this.root, {this.onDamaged});

  final Directory root;

  /// Told of a file that was there and could not be read.
  final void Function(String fileName)? onDamaged;

  static final _fileName = RegExp(r'^[0-9a-f]{16}\.json$');

  /// The largest result file read: a summary is a few kilobytes, and one
  /// from the sync folder is checked against the same ceiling.
  static const largestFile = _largest;

  /// Whether [name] is a result file's name, as [ArtifactId.fileName]
  /// makes them.
  static bool isFileName(String name) => _fileName.hasMatch(name);

  Directory _dir(String kind) =>
      Directory('${root.path}${Platform.pathSeparator}$kind');

  File _file(ArtifactId id, [String suffix = '']) => File(
    '${_dir(id.kind).path}${Platform.pathSeparator}${id.fileName}$suffix',
  );

  Future<Artifact?> read(ArtifactId id) async {
    final a = await _readFile(_file(id));
    return a?.id == id ? a : null;
  }

  /// The reply [id] was read from, as received.
  Future<String?> readRaw(ArtifactId id) async {
    final f = _file(id, '.raw');
    return await f.exists() ? f.readAsString() : null;
  }

  /// Saves [artifact], keeping the one it replaces as the previous version.
  /// An edited result is replaced only with [replaceEdited].
  Future<void> write(
    Artifact artifact, {
    String? raw,
    bool replaceEdited = false,
  }) async {
    final file = _file(artifact.id);
    final old = await read(artifact.id);
    if (old != null && old.edited && !artifact.edited && !replaceEdited) {
      throw ArtifactEditedError(artifact.id);
    }
    await file.parent.create(recursive: true);
    if (old != null) await file.copy(_file(artifact.id, '.prev').path);
    await _atomic(file, jsonEncode(artifact.toJson()));
    final rawFile = _file(artifact.id, '.raw');
    if (raw != null) {
      await _atomic(rawFile, raw);
    } else if (await rawFile.exists()) {
      await rawFile.delete();
    }
  }

  /// Puts the previous version back. False when there is none.
  Future<bool> undo(ArtifactId id) async {
    final prev = _file(id, '.prev');
    final before = await _readFile(prev);
    if (before?.id != id) return false;
    await prev.rename(_file(id).path);
    final raw = _file(id, '.raw');
    if (await raw.exists()) await raw.delete();
    return true;
  }

  /// Every result of [canonicalUrl], every kind and language.
  Future<List<Artifact>> readFor(String canonicalUrl) async => [
    await for (final a in readAll())
      if (a.id.canonicalUrl == canonicalUrl) a,
  ];

  Stream<Artifact> readAll({String? kind}) async* {
    if (!await root.exists()) return;
    await for (final dir in root.list()) {
      if (dir is! Directory) continue;
      final name = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (!_kindName.hasMatch(name) || kind != null && name != kind) continue;
      await for (final f in dir.list()) {
        if (f is! File || !_fileName.hasMatch(f.uri.pathSegments.last)) {
          continue;
        }
        final a = await _readFile(f);
        if (a != null && a.id.kind == name) yield a;
      }
    }
  }

  /// Removes every result of [canonicalUrl], with their previous versions
  /// and replies. Returns how many results went.
  Future<int> removeClip(String canonicalUrl) async {
    var count = 0;
    for (final a in await readFor(canonicalUrl)) {
      for (final suffix in const ['', '.prev', '.raw']) {
        final f = _file(a.id, suffix);
        if (await f.exists()) await f.delete();
      }
      count++;
    }
    return count;
  }

  /// Removes every result [test] picks, with its previous version and
  /// reply. Returns how many went.
  Future<int> removeWhere(bool Function(Artifact a) test) async {
    final gone = [
      await for (final a in readAll())
        if (test(a)) a,
    ];
    for (final a in gone) {
      for (final suffix in const ['', '.prev', '.raw']) {
        final f = _file(a.id, suffix);
        if (await f.exists()) await f.delete();
      }
    }
    return gone.length;
  }

  /// Removes everything, and says how many results there were.
  Future<int> clear() async {
    final count = await readAll().length;
    if (await root.exists()) await root.delete(recursive: true);
    return count;
  }

  Future<Artifact?> _readFile(File f) async {
    if (!await f.exists()) return null;
    final name = f.uri.pathSegments.last;
    try {
      if (await f.length() > _largest) throw const FormatException('size');
      final a = Artifact.fromJson(jsonDecode(await f.readAsString()));
      if (a == null) onDamaged?.call(name);
      return a;
    } on FormatException {
      onDamaged?.call(name);
      return null;
    } on FileSystemException {
      onDamaged?.call(name);
      return null;
    }
  }

  static Future<void> _atomic(File file, String text) async {
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
  }
}

/// A print of [text]: equal texts give equal prints.
String printOfText(String text) =>
    TranscriptStore.nameFor(text, 'print').replaceFirst('.json', '');
