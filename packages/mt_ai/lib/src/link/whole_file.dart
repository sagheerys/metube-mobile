import 'dart:io';

/// Puts a request file into an inbox Ember polls, whole. Written straight
/// into the inbox, it exists empty for a moment before its text arrives,
/// and on a busy machine Ember can read it then, take it for nothing and
/// delete it: the request is lost and the assistant waits for an answer
/// that never comes. So it is written beside the inbox, in the folder
/// above it that nothing lists, and moved in at once.
Future<void> writeRequestWhole(File request, String text) async {
  final inbox = request.parent;
  await inbox.create(recursive: true);
  // Two assistants can ask for the same clip at the same moment; each
  // writes a side file of its own.
  final name = request.uri.pathSegments.last;
  final side = File(
    '${inbox.parent.path}${Platform.pathSeparator}'
    '$name.$pid.${DateTime.now().microsecondsSinceEpoch}.part',
  );
  await side.writeAsString(text, flush: true);
  for (var tries = 1; ; tries++) {
    try {
      await side.rename(request.path);
      return;
    } on FileSystemException {
      // Ember is reading the request this one replaces, for a moment.
      if (tries >= 5) {
        try {
          await side.delete();
        } on FileSystemException {
          // Left beside the inbox, where nothing reads it.
        }
        rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }
}
