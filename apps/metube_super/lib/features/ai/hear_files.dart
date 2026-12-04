import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:path_provider/path_provider.dart';

/// Where a clip waits between the server and the provider; emptied after.
final hearFolderProvider = FutureProvider<Directory>(
  (ref) async => Directory('${(await getTemporaryDirectory()).path}/hear'),
);

/// A folder of [canonicalUrl]'s own inside [hearFolderProvider], so two
/// hearings never write over or delete each other's files.
Future<Directory> hearFolderFor(Ref ref, String canonicalUrl) async {
  final base = await ref.read(hearFolderProvider.future);
  final id = canonicalUrl.hashCode.toUnsigned(32).toRadixString(16);
  return Directory('${base.path}/$id').create(recursive: true);
}

/// [server]'s file into [path], for hearing here or by the provider.
/// Unless the file is to be pulled [whole] and its sound cut after, it
/// stops once the server says it is past the limit, where its size is
/// known.
Future<String> pullForHearing(
  MeTubeApiClient api,
  String server,
  String path,
  TransferCancel? cancel,
  void Function(double share) onShare, {
  required bool whole,
}) async {
  var over = false;
  try {
    return await Transfer(api: api).pull(
      serverFilename: server,
      savePath: path,
      cancel: cancel,
      onBytes: (received, total) {
        if (total > 0) onShare(received / total);
        if (!whole && total > Hearing.maxBytes && !over) {
          over = true;
          cancel?.cancel();
        }
      },
    );
  } on CancelledException {
    if (over) {
      throw AiFailure(AiFailureKind.inputTooLong, code: 'file_too_large');
    }
    throw AiFailure(AiFailureKind.cancelled);
  } on MTApiException catch (e) {
    // The server, not the provider: said as such.
    throw AiFailure(AiFailureKind.unreachable, code: 'server', message: '$e');
  }
}

/// Deletes a scratch file of a hearing; a file that stays is no failure.
Future<void> removeHeardFile(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    // A file left in the cache folder is cleared with it; never a failure.
  }
}

/// Deletes a hearing's own folder with whatever it still holds.
Future<void> removeHeardFolder(Directory folder) async {
  try {
    if (await folder.exists()) await folder.delete(recursive: true);
  } on FileSystemException {
    // As above: the cache folder is cleared with it.
  }
}
