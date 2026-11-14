import 'dart:io';

/// The companion's own log: one line per call — when, which tool, which
/// clip, how big the answer was, and whether it worked. Never a search
/// phrase, a title or a line of a transcript: what the assistant read is
/// the user's business, and the log may be shared with a bug report.
///
/// Lines go to stderr, which assistants keep in their own logs, and to a
/// file Ember shows on the link page. Never to stdout: that belongs to the
/// protocol, and one stray line there breaks the connection.
class CompanionLog {
  CompanionLog(this.file, {IOSink? stderrSink}) : _err = stderrSink ?? stderr;

  final File? file;
  final IOSink _err;

  /// Past this size the file is renamed to `.1`, replacing the previous
  /// one, so the log never grows without bound.
  static const maxBytes = 512 * 1024;

  void call(
    String tool, {
    String? clip,
    int? chars,
    int? results,
    required bool ok,
  }) {
    write(
      [
        'call $tool',
        'clip=${clip ?? '-'}',
        if (results != null) 'results=$results',
        if (chars != null) 'chars=$chars',
        ok ? 'ok' : 'error',
      ].join(' '),
    );
  }

  /// A line of the log, prefixed with the time and the `[mcp]` tag that
  /// Ember's diagnostic logs filter by.
  void write(String message) {
    final line = '${DateTime.now().toUtc().toIso8601String()} [mcp] $message';
    _err.writeln(line);
    final f = file;
    if (f == null) return;
    try {
      if (f.existsSync() && f.lengthSync() > maxBytes) {
        final old = File('${f.path}.1');
        if (old.existsSync()) old.deleteSync();
        f.renameSync(old.path);
      }
      f.parent.createSync(recursive: true);
      f.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    } on FileSystemException {
      // A log that cannot be written must not stop the assistant's call;
      // the same line has already gone to stderr.
    }
  }
}
