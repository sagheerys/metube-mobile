import 'dart:io';

import 'library_snapshot.dart';
import 'linked_library.dart';

/// The files the app and the companion share in the data folder: the
/// snapshot the app writes, and the log the companion writes.
class LinkFiles {
  LinkFiles(this.dataDir);

  /// Ember's data folder (`%APPDATA%\MeTube Ember`).
  final Directory dataDir;

  File get snapshot => LinkedLibrary(dataDir).snapshotFile;

  File get log => File(_join([dataDir.path, 'link', logName]));

  static const logName = 'companion.log';

  /// Writes [s] where the companion reads it. The new text goes to a side
  /// file first and is then moved over the old one, so an assistant reading
  /// at that moment sees the old snapshot or the new one, never half of it.
  Future<void> write(LibrarySnapshot s) async {
    final target = snapshot;
    await target.parent.create(recursive: true);
    final side = File('${target.path}.new');
    await side.writeAsString(s.encode(), flush: true);
    await side.rename(target.path);
    await _touchLog();
  }

  /// Removes the snapshot, so the companion tells the assistant that
  /// nothing is shared. Nothing of the library stays on disk for it.
  Future<void> remove() async {
    for (final f in [snapshot, File('${snapshot.path}.new')]) {
      try {
        await f.delete();
      } on FileSystemException {
        // Already gone.
      }
    }
  }

  /// The companion appends to the log. Creating it here, from the app,
  /// matters for assistants installed from the Microsoft Store: what such
  /// an app creates under AppData is redirected to its own private copy,
  /// while an existing file is written in place where the app can read it.
  Future<void> _touchLog() async {
    final f = log;
    if (await f.exists()) return;
    try {
      await f.create(recursive: true);
    } on FileSystemException {
      // The log is a convenience; the link works without it.
    }
  }
}

String _join(List<String> parts) => parts.join(Platform.pathSeparator);
