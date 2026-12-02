import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart';

/// A cache that holds nothing and whose every download is answered
/// [status].
class _Answers extends Fake implements BaseCacheManager {
  _Answers(this.status);

  final int status;

  @override
  Future<FileInfo?> getFileFromCache(
    String key, {
    bool ignoreMemCache = false,
  }) async => null;

  @override
  Future<FileInfo> downloadFile(
    String url, {
    String? key,
    Map<String, String>? authHeaders,
    bool force = false,
  }) => throw HttpExceptionWithStatus(status, 'answered $status');
}

/// What an online cover's answer means for keeping it.
void main() {
  const site = 'https://scontent.cdninstagram.com/v/t51/expired.jpg';
  const server = 'http://nas.local:8081/download/clip.jpg';
  bool isServer(String url) => url.startsWith('http://nas.local:8081');

  Future<FetchedCover> fetch(String url, int status) => cachedCoverFetcher(
    _Answers(status),
    (_) => const {},
    isServer: isServer,
  )(url);

  test('**the guard**: an expired cover address that a site now refuses is '
      'gone, so a frame of the clip takes its place', () async {
    expect((await fetch(site, 403)).gone, isTrue);
    expect((await fetch(site, 401)).gone, isTrue);
  });

  test('**the guard**: the same refusal from the server is a wrong password '
      'or an Access refusal, tried again later, never gone', () async {
    expect((await fetch(server, 403)).gone, isFalse);
    expect((await fetch(server, 401)).gone, isFalse);
  });

  test('missing is gone; a server error is tried again', () async {
    expect((await fetch(site, 404)).gone, isTrue);
    expect((await fetch(site, 410)).gone, isTrue);
    expect((await fetch(site, 500)).gone, isFalse);
  });
}
