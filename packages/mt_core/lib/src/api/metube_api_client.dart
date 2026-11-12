import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/mt_constants.dart';
import '../models/channel_subscription.dart';
import '../models/history_response.dart';
import '../models/server_folders.dart';
import '../models/quality.dart';
import '../models/server_version.dart';
import '../urls/playlist_detector.dart';
import '../urls/server_path.dart';
import '../urls/url_kit.dart';
import 'api_exceptions.dart';
import 'capped_body.dart';
import 'cloudflare_access.dart';
import 'cloudflare_redirects.dart';
import 'live_update.dart';
import 'metube_api.dart';
import 'server_config.dart';

export 'server_config.dart';

part 'metube_api_client_cookies.dart';
part 'metube_api_client_core.dart';
part 'metube_api_client_files.dart';
part 'metube_api_client_subscriptions.dart';
part 'metube_live.dart';

/// The one MeTube client. **All** network traffic towards the server goes
/// through here (rule 1). Every endpoint follows `docs/SERVER-API.md` §2
/// exactly.
class MeTubeApiClient
    with _ApiCore, _SubscriptionCalls, _CookieCalls, _FileCalls
    implements MeTubeApi {
  MeTubeApiClient({required this.config, Dio? dio}) : _dio = dio ?? Dio() {
    _dio.options = BaseOptions(
      connectTimeout: MTConstants.connectTimeout,
      receiveTimeout: MTConstants.receiveTimeout,
      // The response can arrive as text, so plain first and then a
      // defensive json.decode (§1).
      responseType: ResponseType.plain,
      validateStatus: (status) => status != null && status < 600,
    );
    final auth = config.basicAuthHeader;
    if (auth != null) {
      _dio.options.headers['Authorization'] = auth;
    }
    // Empty unless a complete pair is set and the address is https.
    _dio.options.headers.addAll(config.accessHeaders);
    guardCloudflareRedirects(_dio, config);
  }

  @override
  final ServerConfig config;
  @override
  final Dio _dio;

  /// Streaming headers for the players (just_audio, video_player).
  @override
  Map<String, String> get streamingHeaders => {
    if (config.basicAuthHeader != null)
      'Authorization': config.basicAuthHeader!,
    ...config.accessHeaders,
    'Connection': 'keep-alive',
  };

  /// §2.1: valid means 200 plus a JSON map carrying both `done` and
  /// `queue`.
  @override
  Future<void> testConnection({Duration? timeout}) async {
    final response = await _request(
      () => _dio.get<String>(
        '${config.baseUrl}/history',
        queryParameters: {'limit': 1},
        options: Options(
          receiveTimeout: timeout ?? MTConstants.testConnectionTimeout,
        ),
      ),
    );
    final decoded = _decode(response);
    if (!HistoryResponse.looksLikeMeTube(decoded)) {
      throw const NotMeTubeServerException();
    }
  }

  /// §2.3: the full history used for polling.
  @override
  Future<HistoryResponse> fetchHistory() async {
    final response = await _request(
      () => _dio.get<String>('${config.baseUrl}/history'),
    );
    final decoded = _decode(response);
    if (!HistoryResponse.looksLikeMeTube(decoded)) {
      throw const NotMeTubeServerException();
    }
    return HistoryResponse.fromJson(Map<String, dynamic>.from(decoded as Map));
  }

  /// §2.6: what the server says it is, or **null for every reason it might
  /// not say**.
  ///
  /// Older MeTubes have no such endpoint (404), a proxy may answer with an
  /// HTML page, and an image built by hand reports `dev`. None of those is
  /// a fault worth a message: the status card shows "unknown" and the rest
  /// of the app never asks. So this swallows its errors rather than
  /// classifying them — the one place in the client that does, because it
  /// is the one call whose failure means nothing.
  @override
  Future<ServerVersion?> fetchVersion({Duration? timeout}) async {
    try {
      final response = await _request(
        () => _dio.get<String>(
          '${config.baseUrl}/version',
          options: Options(
            receiveTimeout: timeout ?? MTConstants.testConnectionTimeout,
          ),
        ),
      );
      return ServerVersion.fromJson(_decode(response));
    } on Object {
      return null;
    }
  }

  /// **The name of the compatibility preset defined on the server**
  /// (measured 2026-09-08).
  ///
  /// `codec:h264` alone is not enough for Facebook: MeTube's format chain
  /// has three steps and the middle one carries **no codec filter**:
  /// `bestvideo[h264]+ba`, then `bestvideo+ba`, then `best`. Facebook's
  /// separate formats are all av01, so the first step fails and the
  /// **second picks av1 at 1440x2560** before the third can reach `hd`,
  /// which is **h264 at 720x1280 and genuinely present** (verified with
  /// ffprobe). H.264 is available and skipped over.
  ///
  /// The cure is to skip the middle step, and that is a `format` we do not
  /// build here but the server does. So a preset is defined by name on the
  /// container and the app sends **only its name**: no free-form yt-dlp
  /// options, so `ALLOW_YTDL_OPTIONS_OVERRIDES` never has to be opened.
  static const compatPreset = 'compat_h264';

  /// §2.2: adding a link. **The quality rule is applied here**, whatever
  /// the caller does: an audio-only site is always sent as `audio`. A
  /// numeric quality goes through as a height ceiling on any video site;
  /// when a site outside YouTube cannot meet it, the download engine
  /// retries once at `best`.
  ///
  /// **Playback compatibility ([compatibleVideo])**, from field report
  /// 2026-09-03: "YouTube clips in reels look torn and unclear". Measured
  /// on a real server: `quality:best` alone yields **VP9 or AV1 in webm**
  /// (av1 1920x1080, vp9 480x848), and hardware AV1 decoding is missing
  /// from most phones, so a software decoder takes over and falls behind
  /// the frames: a torn picture.
  ///
  /// `format:mp4` alone is **not enough** (measured: it produced av1 inside
  /// mp4).
  ///
  /// And `codec` on its own **is ignored unless `download_type` is sent
  /// with it**, measured twice: without it the record comes back
  /// `codec:auto` with an av1 file; with it, `codec:h264` and an **h264
  /// Main / aac LC** file. So all three go together or none do, which is
  /// exactly the set MeTube's own interface sends.
  ///
  /// **Never sent with `audio`**: `format:mp4` on an audio path changes the
  /// requested container. [compatPreset] covers what `codec` cannot.
  @override
  Future<void> add(
    String url,
    Quality quality, {
    bool compatibleVideo = false,
    String? folder,
  }) async {
    final applied = quality.applyRule(url);
    // **`best` only**: the selector is fixed with no `[height<=…]`, so
    // sending it alongside a numeric quality swallows the height ceiling
    // and downloads 1080p for someone who asked for 720p.
    final withPreset = compatibleVideo && applied == Quality.best;
    try {
      await _postAdd(
        url,
        applied,
        compatibleVideo: compatibleVideo,
        preset: withPreset,
        folder: folder,
      );
    } on ServerErrorException {
      if (!withPreset) rethrow;
      // **A server that does not know this preset answers 400** — and an
      // open-source app runs on containers nobody configured. Retrying
      // without the preset restores yesterday's behaviour instead of
      // failing the download outright.
      await _postAdd(
        url,
        applied,
        compatibleVideo: compatibleVideo,
        preset: false,
        folder: folder,
      );
    }
  }

  Future<void> _postAdd(
    String url,
    Quality applied, {
    required bool compatibleVideo,
    required bool preset,
    String? folder,
  }) async {
    final response = await _request(
      () => _dio.post<String>(
        '${config.baseUrl}/add',
        data: jsonEncode({
          ..._downloadOptions(
            url,
            applied,
            compatibleVideo: compatibleVideo,
            preset: preset,
          ),
          // **What we take for a single item stays single on the server**
          // (field report 2026-09-08). `PlaylistDetector` recognises
          // YouTube playlists and SoundCloud `/sets/` only; an artist page,
          // an `/albums` URL or a channel looks like one clip to it, and
          // yt-dlp expands it server-side into dozens. The damage is worse
          // in Lite: twenty download, one is pulled, and nineteen orphans
          // stay on the family server with nobody deleting them.
          //
          // Measured on a real server: a three-track album plus this limit
          // yielded one download.
          if (!PlaylistDetector.isPlaylist(url)) 'playlist_item_limit': 1,
          // Omitted for the top: a server with CUSTOM_DIRS off rejects any
          // `folder` field, so a plain add must not send one.
          if (ServerPath.cleanFolder(folder ?? '') case final dir
              when dir.isNotEmpty)
            'folder': dir,
        }),
        options: Options(contentType: 'application/json'),
      ),
    );
    _throwIfBodyError(_decode(response));
  }

  /// The server's own ceiling, mirrored so the app can refuse first.
  static const cookiesMaxBytes = 1000000;

  /// §2.2: subtitles alone. `prefer_manual` takes a creator's own track
  /// when there is one and falls back to the automatic one, which most
  /// YouTube videos have.
  @override
  Future<void> addCaptions(String url, {required String language}) async {
    final response = await _request(
      () => _dio.post<String>(
        '${config.baseUrl}/add',
        data: jsonEncode({
          'url': url,
          'download_type': 'captions',
          'format': 'srt',
          'quality': 'best',
          'subtitle_language': language,
          'subtitle_mode': 'prefer_manual',
        }),
        options: Options(contentType: 'application/json'),
      ),
    );
    _throwIfBodyError(_decode(response));
  }

  /// §2.5: deletion uses the canonicalUrl that came from `/history`, and
  /// nothing else.
  @override
  Future<void> delete(
    List<String> canonicalUrls, {
    String where = 'done',
  }) async {
    final response = await _request(
      () => _dio.post<String>(
        '${config.baseUrl}/delete',
        data: jsonEncode({'ids': canonicalUrls, 'where': where}),
        options: Options(contentType: 'application/json'),
      ),
    );
    _throwIfBodyError(_decode(response));
  }

  @override
  Stream<MTLiveUpdate> liveUpdates() => _liveUpdates(this);

  @override
  Future<ServerFolders?> fetchFolders({Duration? timeout}) =>
      _fetchFolders(this, timeout ?? MTConstants.foldersTimeout);

  void close() => _dio.close(force: true);
}
