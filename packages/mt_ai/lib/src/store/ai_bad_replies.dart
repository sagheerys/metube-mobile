import 'dart:convert';
import 'dart:io';

/// The last answers a model gave that could not be read as they were
/// asked for. "The answer did not match" cannot be looked into without the
/// answer itself, and asking again costs again.
///
/// They hold the clip's words as the model wrote them back, so they stay
/// on this device: outside the log, the sync folder and the backup, copied
/// only by a tap of the user's, and erased with everything AI made.
final class AiBadReplies {
  AiBadReplies(this.dir, {this.kept = 20, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Directory dir;

  /// How many are kept; the oldest goes when one more comes.
  final int kept;
  final DateTime Function() _clock;

  /// Keeps [raw] with what it was for, and returns the name it is kept
  /// under, which the failure carries so its message can offer the copy.
  Future<String> keep({
    required String task,
    required String model,
    required String why,
    required String raw,
  }) async {
    await dir.create(recursive: true);
    final now = _clock().toUtc();
    final id = '${now.microsecondsSinceEpoch}';
    final file = File('${dir.path}${Platform.pathSeparator}$id.json');
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(
      jsonEncode({
        'task': task,
        'model': model,
        'why': why,
        'at': now.toIso8601String(),
        'raw': raw,
      }),
      flush: true,
    );
    await temp.rename(file.path);
    await _trim();
    return id;
  }

  /// The kept answer [id] as one text to paste in a report: what it was
  /// for and why it failed, then the answer. Null once it is gone.
  Future<String?> read(String id) async {
    if (!RegExp(r'^\d+$').hasMatch(id)) return null;
    final file = File('${dir.path}${Platform.pathSeparator}$id.json');
    try {
      final json = jsonDecode(await file.readAsString());
      if (json is! Map) return null;
      return [
        '${json['task']} · ${json['model']} · ${json['at']}',
        '${json['why']}',
        '',
        '${json['raw']}',
      ].join('\n');
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// How many are kept now.
  Future<int> count() async => (await _files()).length;

  /// Erases them all, with everything else AI made.
  Future<int> clear() async {
    final files = await _files();
    for (final f in files) {
      await _delete(f);
    }
    return files.length;
  }

  Future<void> _trim() async {
    final files = await _files();
    for (var i = 0; i < files.length - kept; i++) {
      await _delete(files[i]);
    }
  }

  /// Oldest first: the names are the times they were kept.
  Future<List<File>> _files() async {
    if (!await dir.exists()) return const [];
    final out = [
      await for (final e in dir.list())
        if (e is File && RegExp(r'[\\/]\d+\.json$').hasMatch(e.path)) e,
    ];
    int stamp(File f) =>
        int.parse(RegExp(r'(\d+)\.json$').firstMatch(f.path)!.group(1)!);
    out.sort((a, b) => stamp(a).compareTo(stamp(b)));
    return out;
  }

  static Future<void> _delete(File f) async {
    try {
      await f.delete();
    } on FileSystemException {
      // Already gone, or held for a moment: the next trim takes it.
    }
  }
}
