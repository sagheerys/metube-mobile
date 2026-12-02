import 'dart:io';

import 'package:flutter/services.dart';

/// Thrown when clips stayed on the phone because Android would not let the
/// app delete them and the user did not allow it in Android's own dialog.
class MediaDeleteRefusedException implements Exception {
  const MediaDeleteRefusedException({required this.left, this.deleted = 0});

  /// How many are still on the phone.
  final int left;

  /// How many of the same request were deleted all the same.
  final int deleted;

  @override
  String toString() =>
      'MediaDeleteRefusedException: $left left, $deleted deleted';
}

/// Removing downloads from the phone's shared storage.
///
/// **A path is not always enough.** Android lets an app delete by path
/// only the shared files it records as that app's own, and forgets the
/// owner when the app's data is cleared, when the app is installed again,
/// and for files a phone transfer brought back. From then on the delete
/// fails with "no such file" for a file that is there. Such files are
/// asked for together, in Android's own dialog, which deletes them itself.
class MTMediaRemover {
  const MTMediaRemover({
    this.channel = const MethodChannel('mt/media_delete'),
    this.deleteFile = _delete,
  });

  final MethodChannel channel;

  /// How one file is deleted by its path; a test stands in for Android's
  /// refusal here.
  final Future<void> Function(File file) deleteFile;

  static Future<void> _delete(File file) => file.delete();

  /// Deletes every file at [paths], and returns those still on the phone:
  /// the ones Android refused and the user did not let go. A file already
  /// gone counts as deleted.
  Future<Set<String>> deleteAll(Iterable<String> paths) async {
    final refused = <String>[];
    for (final path in paths) {
      final file = File(path);
      try {
        if (await file.exists()) await deleteFile(file);
        // Android 14 and later answer a refused delete with no error at
        // all (measured on the emulator, Android 16): the file is simply
        // still there.
        if (await file.exists()) refused.add(path);
      } on FileSystemException {
        refused.add(path);
      }
    }
    if (refused.isEmpty) return const {};
    await askSystem(refused);
    // The system may take fewer than it was asked for: what is left is
    // what is on the disk.
    return {
      for (final path in refused)
        if (await File(path).exists()) path,
    };
  }

  /// Asks the user, in Android's dialog, to delete the files at [paths].
  /// True when they agreed.
  Future<bool> askSystem(List<String> paths) async {
    if (paths.isEmpty) return false;
    try {
      return await channel.invokeMethod<bool>('requestDelete', {
            'paths': paths,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
