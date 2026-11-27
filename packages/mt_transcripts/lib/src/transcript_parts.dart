part of 'transcript_store.dart';

/// A translation still under way, kept beside the finished files under a
/// name [TranscriptStore.readAll] never reads.
extension TranscriptParts on TranscriptStore {
  /// What a translation has done so far, kept beside the finished files
  /// under a name [readAll] never reads: a run cut short resumes from it,
  /// and a half-made language is never shown as a transcript.
  Future<void> writePart(Transcript part) async {
    await root.create(recursive: true);
    final file = _partFile(part.canonicalUrl, part.language);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(part.toJson()), flush: true);
    await temp.rename(file.path);
  }

  /// The translation of [canonicalUrl] into [language] still under way.
  Future<Transcript?> readPart(String canonicalUrl, String language) async {
    final file = _partFile(canonicalUrl, language);
    if (!await file.exists()) return null;
    final part = TranscriptStore._decode(await file.readAsString());
    return part?.canonicalUrl == canonicalUrl && part?.language == language
        ? part
        : null;
  }

  Future<void> removePart(String canonicalUrl, String language) async {
    final file = _partFile(canonicalUrl, language);
    if (await file.exists()) await file.delete();
  }

  // Named from the clip and the language it is made into: one translation
  // into a language is under way at a time.
  File _partFile(String canonicalUrl, String language) => _file(
    '${TranscriptStore.nameFor(canonicalUrl, language)}${TranscriptStore._part}',
  );
}
