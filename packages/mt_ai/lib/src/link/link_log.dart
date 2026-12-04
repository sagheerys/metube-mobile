import 'dart:convert';
import 'dart:io';

/// One line of the companion's log, as the app shows it under "what the
/// assistant read".
class LinkLogEntry {
  const LinkLogEntry({
    required this.at,
    this.tool,
    this.clip,
    this.results,
    this.chars,
    this.state,
    this.ok = true,
    this.refused = false,
  });

  /// What a preparing call found: `asked` for a new request, `preparing` or
  /// `ready` when the assistant checked on one. Null for other tools, and for
  /// lines from an older companion that did not write this field.
  final String? state;

  final DateTime at;

  /// The tool the assistant called; null for the line the companion writes
  /// when an assistant starts it.
  final String? tool;
  final String? clip;
  final int? results;
  final int? chars;
  final bool ok;

  /// The clip was outside the user's choice (or does not exist). Lines from an
  /// older companion that did not write this mark read as a plain error.
  final bool refused;

  bool get isStart => tool == null;

  static final _line = RegExp(r'^(\S+) \[mcp\] (.*)$');

  /// The entry [line] records, or null for a line that is not a call or a
  /// start (a warning, or a line from another version).
  static LinkLogEntry? parse(String line) {
    final m = _line.firstMatch(line.trim());
    if (m == null) return null;
    final at = DateTime.tryParse(m.group(1)!);
    if (at == null) return null;
    final words = m.group(2)!.split(' ');
    if (words.first.startsWith('started')) return LinkLogEntry(at: at);
    if (words.length < 3 || words.first != 'call') return null;
    String? field(String name) {
      for (final w in words) {
        if (w.startsWith('$name=')) return w.substring(name.length + 1);
      }
      return null;
    }

    final clip = field('clip');
    return LinkLogEntry(
      at: at,
      tool: words[1],
      clip: clip == null || clip == '-' ? null : clip,
      results: int.tryParse(field('results') ?? ''),
      chars: int.tryParse(field('chars') ?? ''),
      state: field('state'),
      ok: words.last == 'ok',
      refused: words.last == 'refused',
    );
  }
}

/// The entries of the companion log in [file] and its older copy, newest
/// first, at most [max] of them. An unreadable log reads as empty: it is a
/// record for the user, never a reason for the page to fail.
Future<List<LinkLogEntry>> readLinkLog(File file, {int max = 500}) async {
  final entries = <LinkLogEntry>[];
  for (final f in [File('${file.path}.1'), file]) {
    try {
      if (!await f.exists()) continue;
      final text = utf8.decode(await f.readAsBytes(), allowMalformed: true);
      for (final line in const LineSplitter().convert(text)) {
        final e = LinkLogEntry.parse(line);
        if (e != null) entries.add(e);
      }
    } on FileSystemException {
      continue;
    }
  }
  entries.sort((a, b) => b.at.compareTo(a.at));
  return entries.length > max ? entries.sublist(0, max) : entries;
}

/// Empties the log and its older copy, for "clear log". Emptied rather than
/// deleted, so the file stays one the app created (see `LinkFiles`).
Future<void> clearLinkLog(File file) async {
  for (final f in [file, File('${file.path}.1')]) {
    try {
      if (await f.exists()) await f.writeAsString('', flush: true);
    } on FileSystemException {
      // Cleared what could be cleared.
    }
  }
}
