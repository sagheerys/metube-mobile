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

  /// Past this size the file is copied to `.1`, replacing the previous
  /// copy, and emptied, so the log never grows without bound.
  static const maxBytes = 512 * 1024;

  void call(
    String tool, {
    String? clip,
    int? chars,
    int? results,
    String? state,
    required bool ok,
    bool refused = false,
  }) {
    write(
      [
        'call $tool',
        'clip=${clip ?? '-'}',
        // One word from a fixed set, so the line still never carries
        // anything the assistant read.
        if (state != null && _state.hasMatch(state)) 'state=$state',
        if (results != null) 'results=$results',
        if (chars != null) 'chars=$chars',
        ok
            ? 'ok'
            : refused
            ? 'refused'
            : 'error',
      ].join(' '),
    );
  }

  static final _state = RegExp(r'^[a-z]{1,16}$');

  /// A line of the log, prefixed with the time and the `[mcp]` tag that
  /// Ember's diagnostic logs filter by.
  void write(String message) {
    final line = '${DateTime.now().toUtc().toIso8601String()} [mcp] $message';
    _err.writeln(line);
    final f = file;
    if (f == null) return;
    try {
      if (f.existsSync() && f.lengthSync() > maxBytes) {
        // Emptied in place rather than renamed: an assistant installed from
        // the Microsoft Store would put a newly created file in its own
        // private copy of AppData, where Ember could no longer read it.
        f.copySync('${f.path}.1');
        f.writeAsStringSync('', flush: true);
      }
      f.parent.createSync(recursive: true);
      f.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    } on FileSystemException {
      // A log that cannot be written must not stop the assistant's call;
      // the same line has already gone to stderr.
    }
  }
}
