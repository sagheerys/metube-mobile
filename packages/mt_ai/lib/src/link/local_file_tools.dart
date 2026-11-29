import 'dart:io';

import 'library_snapshot.dart';
import 'library_tools.dart';
import 'tool_answer.dart';

/// The tool that tells an assistant with a terminal where a shared clip is
/// kept on this computer, so it works on that file instead of fetching the
/// clip from the internet. Only a path: the companion reads nothing of the
/// file, and an assistant without a terminal cannot open it.
extension LocalFileTools on LibraryTools {
  Future<ToolAnswer> localFile(String id) async {
    final snap = await library.snapshot();
    final clip = SnapshotClip.isClipId(id) ? snap.clip(id) : null;
    if (clip == null) return ToolAnswer.notInScope;
    final path = clip.localFile;
    if (path == null) return _notHere;
    final file = File(path);
    final int size;
    try {
      // The type is checked, not only the name: a folder named like a
      // video is not one.
      if (await FileSystemEntity.type(path) != FileSystemEntityType.file) {
        return _notHere;
      }
      size = await file.length();
    } on FileSystemException {
      return _notHere;
    }
    return ToolAnswer.data(ToolAnswer.sourceLibrary, {
      'clip': clip.id,
      'title': clip.title,
      'path': path,
      'size_bytes': size,
      'note':
          'The clip\'s own copy on the user\'s computer. Read it, or make '
          'new files from it elsewhere; never change, move or delete it. '
          'Only an assistant that can run commands on this computer can '
          'open it.',
    });
  }

  static const _notHere = ToolAnswer.error(
    'This clip has no copy on this computer: it plays from the user\'s '
    'server. Work from its transcript and frames instead.',
  );
}
