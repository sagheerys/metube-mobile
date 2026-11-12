part of 'metube_api_client.dart';

/// **The files themselves** (§2.4): their address, a cheap existence check,
/// the pull to the device, and capped reads of text from the folder.
///
/// A mixin in a `part` file for the same reason as [_ApiCore].
mixin _FileCalls on _ApiCore implements MeTubeApi {
  @override
  Future<String> fetchText(
    String serverFilename, {
    int maxBytes = MTConstants.maxTextFileBytes,
  }) async => utf8.decode(
    await _fetchCapped(downloadUrl(serverFilename), maxBytes, 'text file'),
    allowMalformed: true,
  );

  @override
  Future<String> fetchDownloadIndex() async => utf8.decode(
    // The same ceiling as any text read from the folder.
    await _fetchCapped(
      '${config.baseUrl}/download/',
      MTConstants.maxTextFileBytes,
      'folder index',
      file: false,
    ),
    allowMalformed: true,
  );

  /// A text body from the downloads folder, read no further than [maxBytes]
  /// (see [readCappedBody]).
  Future<List<int>> _fetchCapped(
    String url,
    int maxBytes,
    String what, {
    bool file = true,
  }) async {
    final cancel = CancelToken();
    final Response<ResponseBody> response;
    try {
      response = await _dio.get<ResponseBody>(
        url,
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: MTConstants.textFileTimeout,
        ),
      );
    } on DioException catch (e) {
      throw _networkFailure(e, '/download');
    }
    try {
      _throwIfDownloadRejected(response, file: file);
    } on Object {
      cancel.cancel();
      rethrow;
    }
    final body = response.data;
    if (body == null) return const [];
    try {
      return await readCappedBody(body, maxBytes, cancel, what: what);
    } on DioException catch (e) {
      throw _networkFailure(e, '/download');
    }
  }

  /// §2.4: the pull and stream URL, with the **mandatory filename guard**
  /// inside the client. [serverFilename] is a [ServerPath]: the file's
  /// folder and name, and the route an audio download is served from.
  @override
  String downloadUrl(String serverFilename) {
    if (!ServerPath.isSafe(serverFilename)) {
      throw const UnsafeFilenameException();
    }
    return '${config.baseUrl}/${ServerPath.urlPath(serverFilename)}';
  }

  /// **A one-byte existence check**, the cheapest possible question, on a
  /// timeout of our own.
  ///
  /// The reason is measured: handing a dead URL to `MediaMetadataRetriever`
  /// makes the Android platform retry **ten times with an 8s timeout**,
  /// over 80 seconds that freeze the entire probe queue. Refusing here
  /// takes a fraction of a second.
  ///
  /// **Asked of the server, never of a cache.** A CDN in front (Cloudflare
  /// keeps video files at its edge by default) still answers 206 for a file
  /// the server has deleted, which made a working server look as if it kept
  /// deleted files. A query string the server ignores makes every check a
  /// cache miss; the pulls and streams keep using the cacheable address.
  @override
  Future<bool> fileExists(String serverFilename, {Duration? timeout}) async {
    final String url;
    try {
      url = '${downloadUrl(serverFilename)}?fresh=${_freshTag()}';
    } on UnsafeFilenameException {
      return false;
    }
    try {
      final response = await _dio.get<dynamic>(
        url,
        options: Options(
          // A one-byte range: the server answers 206 without sending the
          // file.
          headers: const {'Range': 'bytes=0-0'},
          responseType: ResponseType.bytes,
          receiveTimeout: timeout ?? MTConstants.probeTimeout,
          sendTimeout: timeout ?? MTConstants.probeTimeout,
        ),
      );
      final status = response.statusCode ?? 0;
      return status == 200 || status == 206;
    } on DioException {
      return false;
    }
  }

  /// §2.4: the actual pull to a file. Never `responseType: bytes` with
  /// `dio.download` (trap §1). One attempt; retries live in `Transfer`.
  @override
  Future<void> downloadTo(
    String serverFilename,
    String savePath, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final url = downloadUrl(serverFilename);
    final Response<dynamic> response;
    try {
      response = await _dio.download(
        url,
        savePath,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
        options: Options(
          receiveTimeout: MTConstants.downloadReceiveTimeout,
          headers: {'Connection': 'keep-alive'},
        ),
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const CancelledException();
      }
      throw _networkFailure(e, '/download');
    }
    _throwIfDownloadRejected(response);
  }
}

/// Classifies the status of a read from the download folder. **A 404 on
/// a file is a missing file, not a missing server**: the server answered
/// for a file it had listed as done, and it was no longer there.
///
/// The folder's own index is not a file: its 404 means a server that
/// does not list the folder, so [file] is false there.
void _throwIfDownloadRejected(Response<dynamic> response, {bool file = true}) {
  final status = response.statusCode ?? 0;
  if (status == 200 || status == 206) return;
  if (status == 401 || status == 403) {
    throw _credentialRejected(response, '/download');
  }
  if (status == 404) {
    throw file
        ? const FileGoneException('HTTP 404 at /download')
        : const NoApiException('HTTP 404 at /download');
  }
  throw ServerErrorException('HTTP $status');
}

int _freshCount = 0;

/// Unique per call, even for two calls in the same microsecond.
String _freshTag() =>
    '${DateTime.now().microsecondsSinceEpoch}-${_freshCount++}';
