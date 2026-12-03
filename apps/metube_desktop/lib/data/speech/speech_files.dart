import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';

import 'speech_catalog.dart';
import 'speech_engine.dart';

/// The engine and models on disk; null until main names the folder.
final speechFilesProvider = Provider<SpeechFiles?>((ref) {
  final folder = ref.watch(speechFolderProvider);
  return folder == null ? null : SpeechFiles(folder);
});

/// The engine and models on disk, in `%LOCALAPPDATA%\MeTube Ember\speech\`:
/// the machine's own folder, since hundreds of megabytes have no place in
/// a roaming profile, and outside the install folder, so an update does
/// not wipe them.
///
/// Nothing here comes with the installer. Each file is fetched when the
/// user turns transcription on, from a pinned address, and checked
/// against its fingerprint before it is used.
class SpeechFiles {
  SpeechFiles(this.root, {PinnedDownloader? downloader})
    : _downloader = downloader ?? PinnedDownloader();

  final Directory root;
  final PinnedDownloader _downloader;

  Directory get engineDir => Directory(_join(root.path, 'engine'));
  Directory get modelsDir => Directory(_join(root.path, 'models'));
  String get program => _join(engineDir.path, speechEngineProgram);
  File model(SpeechModel m) => File(_join(modelsDir.path, m.fileName));
  File get voice => File(_join(modelsDir.path, speechVoiceModel.name));

  /// Every engine file present and matching its fingerprint, and nothing
  /// else beside them. About 12 MB to read, so it is cheap enough to check
  /// before every run: a program altered on disk is never started. The
  /// engine loads its parts from its own folder by name, so a library
  /// added there would run inside it though every listed file matched;
  /// the folder holds only what the unpacking wrote.
  Future<bool> engineIntact() async {
    for (final MapEntry(key: name, value: sha) in speechEngineFiles.entries) {
      final f = File(_join(engineDir.path, name));
      if (!f.existsSync()) return false;
      if (await PinnedDownloader.sha256Of(f) != sha) return false;
    }
    return holdsOnly(engineDir, speechEngineFiles.keys);
  }

  /// A model's file in place at its pinned size. Its fingerprint was
  /// checked when it arrived; reading half a gigabyte again before each
  /// clip would cost more than the clip.
  bool modelPresent(SpeechModel m) =>
      _sized(model(m), m.file.size) &&
      _sized(voice, speechVoiceModel.file.size);

  static bool _sized(File f, int size) =>
      f.existsSync() && f.lengthSync() == size;

  /// What [install] would still fetch for [m], in bytes.
  Future<int> missingBytes(SpeechModel m) async {
    var bytes = 0;
    if (!await engineIntact()) bytes += speechEngineArchive.size;
    if (!_sized(voice, speechVoiceModel.file.size)) {
      bytes += speechVoiceModel.file.size;
    }
    if (!_sized(model(m), m.file.size)) bytes += m.file.size;
    return bytes;
  }

  /// Fetches whatever [m] still lacks: the engine, the voice detector and
  /// the model. [onProgress] gets the bytes fetched so far against all
  /// that was missing. A dropped connection leaves the model's partial
  /// file to be carried on next time.
  Future<void> install(
    SpeechModel m, {
    void Function(int received, int total)? onProgress,
    DownloadCancelToken? cancel,
  }) async {
    final total = await missingBytes(m);
    var before = 0;
    void step(int got, int _) => onProgress?.call(before + got, total);

    if (!await engineIntact()) {
      final zip = File(_join(root.path, 'engine.zip'));
      await _downloader.download(
        speechEngineArchive,
        zip.path,
        onProgress: step,
        cancel: cancel,
      );
      try {
        await _unpackEngine(zip);
      } finally {
        if (zip.existsSync()) await zip.delete();
      }
      before += speechEngineArchive.size;
    }
    if (!_sized(voice, speechVoiceModel.file.size)) {
      await _downloader.download(
        speechVoiceModel.file,
        voice.path,
        onProgress: step,
        cancel: cancel,
      );
      before += speechVoiceModel.file.size;
    }
    if (!_sized(model(m), m.file.size)) {
      await _downloader.download(
        m.file,
        model(m).path,
        onProgress: step,
        cancel: cancel,
      );
    }
  }

  /// Keeps only the pinned files from the archive, and only if each
  /// matches its fingerprint; otherwise the engine folder is left empty.
  Future<void> _unpackEngine(File zip) async {
    final wanted = await Isolate.run(
      () => pickEngineFiles(zip.readAsBytesSync()),
    );
    final dir = engineDir;
    if (dir.existsSync()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    for (final MapEntry(key: name, value: bytes) in wanted.entries) {
      await File(_join(dir.path, name)).writeAsBytes(bytes, flush: true);
    }
    if (!await engineIntact()) {
      await dir.delete(recursive: true);
      throw const PinnedDownloadException(
        PinnedDownloadFailure.mismatch,
        'engine files do not match their fingerprints',
      );
    }
  }

  /// Removes [m]'s file. The engine and the voice detector stay while
  /// another model needs them; with none left they go too.
  Future<void> removeModel(SpeechModel m) async {
    for (final f in [model(m), File('${model(m).path}.part')]) {
      if (f.existsSync()) await f.delete();
    }
    final others = SpeechModel.values.where((o) => o != m && modelPresent(o));
    if (others.isEmpty && root.existsSync()) await root.delete(recursive: true);
  }

  /// Bytes on disk, partial downloads included.
  int sizeOnDisk() {
    if (!root.existsSync()) return 0;
    var bytes = 0;
    for (final f in root.listSync(recursive: true).whereType<File>()) {
      bytes += f.lengthSync();
    }
    return bytes;
  }

  static String _join(String a, String b) => '$a\\$b';
}

/// Whether [dir] holds files named [names] and nothing else: no other
/// file, no folder. Windows names ignore case.
bool holdsOnly(Directory dir, Iterable<String> names) {
  final known = {for (final n in names) n.toLowerCase()};
  for (final e in dir.listSync()) {
    final name = e.path.split(RegExp(r'[\\/]')).last.toLowerCase();
    if (e is! File || !known.contains(name)) return false;
  }
  return true;
}

/// The pinned engine files in a whisper.cpp release archive, by name.
/// Every other entry is ignored. Public for the test that reads the real
/// archive.
Map<String, Uint8List> pickEngineFiles(List<int> zip) {
  final archive = ZipDecoder().decodeBytes(zip);
  final found = <String, Uint8List>{};
  for (final entry in archive.files) {
    if (!entry.isFile) continue;
    final name = entry.name.split('/').last;
    if (speechEngineFiles.containsKey(name)) found[name] = entry.content;
  }
  return found;
}
