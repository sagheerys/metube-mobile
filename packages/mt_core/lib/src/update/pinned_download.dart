import 'dart:io';
import 'dart:typed_data';

import 'package:pointycastle/digests/sha256.dart';

import 'apk_downloader.dart' show DownloadCancelToken;

/// A file the app fetches from a fixed address, whose size and SHA-256 are
/// written into the app: a speech model, or the engine that runs it.
class PinnedFile {
  const PinnedFile({
    required this.url,
    required this.size,
    required this.sha256,
  });

  /// Pinned to a release or a commit, never to a moving branch, so the
  /// bytes behind it cannot change under the fingerprint.
  final String url;
  final int size;

  /// Lower-case hex.
  final String sha256;
}

/// Why a pinned download ended without a file.
enum PinnedDownloadFailure {
  /// No connection, a timeout, or the stream ended early. What arrived is
  /// kept, and the next attempt carries on from it.
  network,

  /// The host answered with something other than the file.
  refused,

  /// Every byte arrived but they are not the pinned file: cut short and
  /// joined wrongly, or altered on the way. The bytes are deleted, since
  /// resuming from them would only reproduce the mismatch.
  mismatch,

  /// The disk could not take the file.
  disk,
}

class PinnedDownloadException implements Exception {
  const PinnedDownloadException(this.failure, this.reason);

  final PinnedDownloadFailure failure;

  /// A technical reason for the logs, never shown to the user as it is.
  final String reason;

  @override
  String toString() => 'PinnedDownloadException(${failure.name}): $reason';
}

/// The user stopped the download. What arrived is deleted, because a
/// stopped download is usually one the user no longer wants on the disk.
class PinnedDownloadCancelled implements Exception {
  const PinnedDownloadCancelled();

  @override
  String toString() => 'PinnedDownloadCancelled';
}

/// Fetches a [PinnedFile] to a path, carrying on from a partial file left
/// by a dropped connection, and moves it into place only once its size and
/// fingerprint match.
///
/// Separate from the update downloader, which starts over every time: an
/// installer is tens of megabytes and fetched once per release, while a
/// model is hundreds of megabytes on a connection that may drop halfway.
class PinnedDownloader {
  PinnedDownloader({HttpClient Function()? clientFactory})
    : _clientFactory = clientFactory ?? HttpClient.new;

  final HttpClient Function() _clientFactory;

  /// Redirects followed by hand, because the host's file store sits behind
  /// one and the `Range` header must reach it.
  static const _maxRedirects = 5;

  /// [onProgress] gets the bytes on disk and the pinned size, including
  /// those kept from an earlier attempt.
  Future<File> download(
    PinnedFile file,
    String savePath, {
    void Function(int received, int total)? onProgress,
    DownloadCancelToken? cancel,
  }) async {
    final target = File(savePath);
    if (await _matches(target, file)) return target;
    final part = File('$savePath.part');
    try {
      await part.parent.create(recursive: true);
    } on FileSystemException catch (e) {
      throw PinnedDownloadException(PinnedDownloadFailure.disk, e.message);
    }
    var have = part.existsSync() ? part.lengthSync() : 0;
    if (have > file.size) {
      await part.delete();
      have = 0;
    }
    if (have < file.size) {
      await _fetch(file, part, have, onProgress, cancel);
    }
    if (!await _matches(part, file)) {
      await _remove(part);
      throw const PinnedDownloadException(
        PinnedDownloadFailure.mismatch,
        'fingerprint mismatch',
      );
    }
    try {
      if (target.existsSync()) await target.delete();
      return await part.rename(savePath);
    } on FileSystemException catch (e) {
      throw PinnedDownloadException(PinnedDownloadFailure.disk, e.message);
    }
  }

  Future<void> _fetch(
    PinnedFile file,
    File part,
    int have,
    void Function(int received, int total)? onProgress,
    DownloadCancelToken? cancel,
  ) async {
    final client = _clientFactory()
      ..connectionTimeout = const Duration(seconds: 20);
    IOSink? sink;
    try {
      final response = await _open(client, Uri.parse(file.url), have);
      final resumed = response.statusCode == HttpStatus.partialContent;
      if (!resumed && response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw PinnedDownloadException(
          PinnedDownloadFailure.refused,
          'HTTP ${response.statusCode}',
        );
      }
      // A host that ignores the range sends the whole file again.
      var received = resumed ? have : 0;
      sink = part.openWrite(mode: resumed ? FileMode.append : FileMode.write);
      onProgress?.call(received, file.size);
      await for (final chunk in response) {
        if (cancel?.isCancelled ?? false) throw const PinnedDownloadCancelled();
        received += chunk.length;
        if (received > file.size) {
          throw const PinnedDownloadException(
            PinnedDownloadFailure.mismatch,
            'longer than pinned',
          );
        }
        sink.add(chunk);
        onProgress?.call(received, file.size);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (received < file.size) {
        throw const PinnedDownloadException(
          PinnedDownloadFailure.network,
          'stream ended early',
        );
      }
    } on PinnedDownloadCancelled {
      await sink?.close();
      sink = null;
      await _remove(part);
      rethrow;
    } on PinnedDownloadException catch (e) {
      await sink?.close();
      sink = null;
      if (e.failure == PinnedDownloadFailure.mismatch) await _remove(part);
      rethrow;
    } on FileSystemException catch (e) {
      await sink?.close();
      sink = null;
      throw PinnedDownloadException(PinnedDownloadFailure.disk, e.message);
    } on IOException catch (e) {
      await sink?.close();
      sink = null;
      throw PinnedDownloadException(PinnedDownloadFailure.network, '$e');
    } finally {
      await sink?.close();
      client.close(force: true);
    }
  }

  Future<HttpClientResponse> _open(HttpClient client, Uri uri, int from) async {
    var at = uri;
    for (var hop = 0; hop <= _maxRedirects; hop++) {
      final request = await client.getUrl(at)
        ..followRedirects = false;
      if (from > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$from-');
      }
      final response = await request.close();
      final location = response.headers.value(HttpHeaders.locationHeader);
      if (response.isRedirect && location != null) {
        await response.drain<void>();
        at = at.resolve(location);
        continue;
      }
      return response;
    }
    throw const PinnedDownloadException(
      PinnedDownloadFailure.refused,
      'too many redirects',
    );
  }

  /// Size first, since it is free; the fingerprint reads the whole file.
  static Future<bool> _matches(File f, PinnedFile pinned) async {
    if (!f.existsSync() || f.lengthSync() != pinned.size) return false;
    return await sha256Of(f) == pinned.sha256.toLowerCase();
  }

  static Future<void> _remove(File f) async {
    try {
      if (f.existsSync()) await f.delete();
    } on FileSystemException {
      // A file that cannot be removed now is checked again before use.
    }
  }

  /// Lower-case hex fingerprint of [f], read in chunks.
  static Future<String> sha256Of(File f) async {
    final digest = SHA256Digest();
    await for (final chunk in f.openRead()) {
      final bytes = chunk is Uint8List ? chunk : Uint8List.fromList(chunk);
      digest.update(bytes, 0, bytes.length);
    }
    final out = Uint8List(digest.digestSize);
    digest.doFinal(out, 0);
    return [for (final b in out) b.toRadixString(16).padLeft(2, '0')].join();
  }
}
