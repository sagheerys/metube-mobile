import 'dart:io';

/// Deletes a test's temporary folder. Windows may hold a file just written
/// for a moment (a log still flushing, the virus scanner reading it), so
/// the folder is asked again for a few seconds, then left: it is the
/// system's temporary one, and a test that passed must not fail over it.
Future<void> removeTempDir(Directory dir) async {
  for (var tries = 0; tries < 40; tries++) {
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
      return;
    } on FileSystemException {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}
