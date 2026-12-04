part of 'metube_api_client.dart';

/// **The request machinery every call shares**: sending, classifying a
/// failure, and decoding the answer defensively.
///
/// A mixin in a `part` file rather than its own library (the file size limit in
/// CONTRIBUTING.md): these members are private to the client, and only a part
/// of the same library can reach them. A mixin rather than an extension so that
/// [MeTubeApiClient] keeps ordinary virtual calls, which a test double that
/// extends it relies on.
mixin _ApiCore {
  ServerConfig get config;
  Dio get _dio;

  /// **The download options `/add` and `/subscribe` share** (§2.2).
  ///
  /// A subscription downloads with exactly the same rules as a one-off:
  /// anything else and the clips that arrive by themselves would be the
  /// AV1-in-webm that the compatibility work exists to prevent.
  Map<String, Object?> _downloadOptions(
    String url,
    Quality applied, {
    required bool compatibleVideo,
    required bool preset,
  }) => {
    'url': url,
    'quality': applied.wire,
    if (compatibleVideo && applied != Quality.audio) ...{
      'download_type': 'video',
      'format': 'mp4',
      'codec': 'h264',
    },
    if (preset) 'ytdl_options_presets': const [MeTubeApiClient.compatPreset],
  };

  /// Defensive JSON decoding: HTML or broken text means this is not a MeTube
  /// server.
  Future<Response<String>> _request(
    Future<Response<String>> Function() send,
  ) async {
    Response<String> response;
    try {
      response = await send();
    } on DioException catch (e) {
      throw _networkFailure(e, _route(e.requestOptions));
    }
    final status = response.statusCode ?? 0;
    final at = _route(response.requestOptions);
    if (status == 401 || status == 403) {
      throw _credentialRejected(response, at);
    }
    if (status == 404) throw NoApiException('HTTP 404 at $at');
    if (status < 200 || status >= 300) {
      final message =
          _extractErrorText(_tryDecode(response.data)) ?? 'HTTP $status';
      _throwClassified(message);
    }
    return response;
  }

  /// A transport failure as a classified error. With a Cloudflare pair set,
  /// a header value the platform refuses to send is reported as the token
  /// being rejected, with a **fixed message**: the platform's own text holds
  /// the secret and must not reach the log.
  MTApiException _networkFailure(DioException e, String at) =>
      config.accessHeaders.isNotEmpty &&
          CloudflareAccess.isRefusedHeaderValue(e)
      ? AccessRejectedException('header value refused at $at')
      : NetworkException('${e.message} at $at');

  /// Which of the server's endpoints a request went to, for the log:
  /// `/history`, `/add`, `/delete`. Only the first step past the server's
  /// own address, as the rest can name a file.
  ///
  /// **Never throws**: it runs inside the error handler, and an address
  /// that cannot be parsed (typed without `http://`) would otherwise
  /// replace the classified error with a raw FormatException.
  String _route(RequestOptions request) {
    try {
      final base = Uri.parse(config.baseUrl).pathSegments.where((s) => s != '');
      final path = request.uri.pathSegments.where((s) => s != '').toList();
      return path.length > base.length ? '/${path[base.length]}' : '/';
    } on FormatException {
      return '/?';
    }
  }

  /// Defensive JSON decoding: HTML or broken text means this is not a
  /// MeTube server.
  dynamic _decode(Response<String> response) {
    final decoded = _tryDecode(response.data);
    if (decoded == null) throw const NotMeTubeServerException();
    return decoded;
  }

  /// Even with a 200 the server can return `{"status":"error","msg":...}`
  /// (§2.2).
  void _throwIfBodyError(dynamic decoded) {
    if (decoded is! Map) return;
    if (decoded['status']?.toString().toLowerCase() == 'error' ||
        decoded.containsKey('error')) {
      _throwClassified(_extractErrorText(decoded) ?? 'server error');
    }
  }
}

/// A 401 or 403, told apart by who sent it: Cloudflare Access turning the
/// service token away, or the server refusing its own password.
AuthFailureException _credentialRejected(
  Response<dynamic> response,
  String at,
) {
  final status = response.statusCode;
  return CloudflareAccess.isAccessRejection(response.headers)
      ? AccessRejectedException('HTTP $status at $at from Cloudflare Access')
      : AuthFailureException('HTTP $status at $at');
}

dynamic _tryDecode(String? body) {
  if (body == null || body.trim().isEmpty) return null;
  try {
    return json.decode(body);
  } on FormatException {
    return null;
  }
}

/// The error from `error` or `msg`, whether it arrives as text or a map.
String? _extractErrorText(dynamic decoded) {
  if (decoded is! Map) return null;
  final raw = decoded['error'] ?? decoded['msg'] ?? decoded['message'];
  if (raw == null) return null;
  if (raw is Map) {
    return raw.values.map((v) => v.toString()).join(' — ');
  }
  final text = raw.toString().trim();
  return text.isEmpty ? null : text;
}

Never _throwClassified(String message) {
  if (UrlKit.isPlatformBlockedError(message)) {
    throw PlatformBlockedException(message);
  }
  throw ServerErrorException(message);
}
