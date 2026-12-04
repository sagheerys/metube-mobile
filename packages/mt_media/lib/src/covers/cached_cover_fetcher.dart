import 'dart:io' show HttpStatus;

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:mt_core/mt_core.dart';

/// Fetches an online cover through the cards' own cache: a picture the
/// cache still holds is used as it is, however old (it may be the last
/// copy left); otherwise it is downloaded, with the server's headers only
/// when the address is the server's.
///
/// **A refusal from a site is a cover that is gone.** Facebook, Instagram and
/// TikTok cover addresses expire after a few days and then answer 403; counted
/// as a passing failure, the cover would wait in vain and a frame of the clip
/// would never take its place. From [isServer]'s own address the same answer
/// means a wrong password or an Access refusal, and stays a failure to try
/// again.
CoverFetcher cachedCoverFetcher(
  BaseCacheManager cache,
  Map<String, String> Function(String url) headersFor, {
  bool Function(String url)? isServer,
}) => (url) async {
  if (await cache.getFileFromCache(url) case final held?) {
    return FetchedCover.found(await held.file.readAsBytes());
  }
  try {
    final got = await cache.downloadFile(url, authHeaders: headersFor(url));
    return FetchedCover.found(await got.file.readAsBytes());
  } on HttpExceptionWithStatus catch (e) {
    final refused =
        e.statusCode == HttpStatus.forbidden ||
        e.statusCode == HttpStatus.unauthorized;
    final server = (isServer ?? (u) => headersFor(u).isNotEmpty)(url);
    return e.statusCode == HttpStatus.notFound ||
            e.statusCode == HttpStatus.gone ||
            (refused && !server)
        ? const FetchedCover.gone()
        : const FetchedCover.failed();
  } on Object {
    return const FetchedCover.failed();
  }
};

/// [cachedCoverFetcher] over the cache the cards use when they name none
/// (the phone apps'), so a cover they showed is not fetched twice.
CoverFetcher defaultCoverFetcher(
  Map<String, String> Function(String url) headersFor, {
  bool Function(String url)? isServer,
}) => cachedCoverFetcher(DefaultCacheManager(), headersFor, isServer: isServer);
