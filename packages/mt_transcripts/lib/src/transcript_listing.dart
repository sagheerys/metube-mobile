part of 'transcript_store.dart';

/// What one reading of the folder knows: the names its listing held, the
/// transcripts it already gave under their own names, and whether a listed
/// file was gone before it could be read.
class _Pass {
  final listed = <String>{};
  final given = <String>{};
  var missed = false;
}

/// Reading the whole folder. Two readers may go through it at once (the
/// search index and a clip's panel at start-up, or another process on the
/// same folder), and each moves a file left under an older name to its
/// own: a file one of them moves is gone from where the other listed it,
/// which the other must take neither for an error nor for a transcript
/// deleted.
extension _Listing on TranscriptStore {
  /// Every transcript file's name and text, once each. Only when a listed
  /// file was gone before it was read is the folder listed again, to meet
  /// it under the name another reader moved it to.
  Stream<(File, String)> _files(_Pass pass, {bool parts = false}) async* {
    if (!await root.exists()) return;
    bool wanted(FileSystemEntity e) =>
        e is File &&
        (e.path.endsWith('.json') ||
            (parts && e.path.endsWith(TranscriptStore._part)));
    final listed = [
      for (final e in await root.list().toList())
        if (wanted(e)) e as File,
    ];
    pass.listed.addAll(listed.map(_nameOf));
    for (final file in listed) {
      final raw = await _text(file);
      if (raw == null) {
        pass.missed = true;
        continue;
      }
      yield (file, raw);
    }
    if (!pass.missed) return;
    for (final e in await root.list().toList()) {
      if (!wanted(e)) continue;
      final name = _nameOf(e as File);
      if (pass.listed.contains(name) || pass.given.contains(name)) continue;
      if (await _text(e) case final raw?) yield (e, raw);
    }
  }

  static String _nameOf(File f) => f.uri.pathSegments.last;

  /// A file's text, or null once it is gone: moved to its own name or
  /// removed since it was listed or looked for.
  Future<String?> _text(File file) async {
    for (var tries = 1; ; tries++) {
      try {
        return await file.readAsString();
      } on PathNotFoundException {
        return null;
      } on PathAccessException {
        // Windows refuses to open a file another reader is renaming, for
        // the moment the rename takes; past a few tries it is a real
        // refusal, for the caller to hear of.
        if (tries == 5) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }
  }

  /// Deletes [file], which may be gone already. Any other failure, a file
  /// held open, is still the caller's to hear of.
  Future<void> _drop(File file) async {
    try {
      await file.delete();
    } on PathNotFoundException {
      // Moved or removed by another reader first.
    }
  }

  Stream<(Transcript, int)> _readAll() async* {
    final pass = _Pass();
    await for (final (entry, raw) in _files(pass)) {
      final transcript = TranscriptStore._decode(raw);
      if (transcript == null) continue;
      final name = _nameOf(entry);
      final ownName = TranscriptStore.nameOf(transcript);
      final size = utf8.encode(raw).length;
      // A name this transcript never had is a collision of the short
      // names, and is left alone.
      if (name == ownName || !_olderNames(transcript).contains(name)) {
        yield (transcript, size);
        continue;
      }
      // What a model wrote before it had a name of its own takes it now,
      // so the deletions synced, which go by that name, reach it.
      final own = _file(ownName);
      if (await own.exists()) {
        try {
          await entry.delete();
        } on FileSystemException {
          // Moved by another reader, or held open by one: cleared later.
        }
        // One the listing held is given under its own name; one another
        // reader moved there since is given here, from the text in hand.
        if (pass.listed.contains(ownName)) continue;
      } else {
        try {
          await entry.rename(own.path);
        } on FileSystemException {
          // Moved by another reader first, or held open by one (Windows
          // refuses to rename an open file) and moved another time: the
          // text in hand is the transcript either way.
        }
      }
      if (pass.given.add(ownName)) yield (transcript, size);
    }
  }

  /// The names [t] may have had before its own.
  Iterable<String> _olderNames(Transcript t) => TranscriptStore.namesFor(
    t.canonicalUrl,
    t.language,
    source: t.source,
  ).skip(1);
}
