import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'ai_endpoint.dart';
import 'ai_failure.dart';
import 'home_network.dart';

/// One request an adapter wants sent.
final class AiHttpRequest {
  const AiHttpRequest(
    this.method,
    this.uri, {
    this.headers = const {},
    this.body,
    this.homeOnly = false,
    this.localOnly = false,
  });

  final String method;
  final Uri uri;
  final Map<String, String> headers;
  final String? body;

  /// Connect only to an address inside the home: a private clip's content.
  final bool homeOnly;

  /// Held inside the home by "local only" read at the moment of sending.
  final bool localOnly;
}

/// What came back, as far as the adapters need it.
final class AiHttpResponse {
  const AiHttpResponse({
    required this.status,
    required this.body,
    this.contentType,
    this.retryAfter,
    this.requestId,
  });

  final int status;
  final String body;
  final String? contentType;
  final Duration? retryAfter;
  final String? requestId;
}

/// Lets the user stop a request that is under way.
final class AiCancel {
  final _done = Completer<void>();

  bool get isCancelled => _done.isCompleted;

  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }

  Future<void> get whenCancelled => _done.future;
}

/// Sends requests to one provider. The adapters only see this, so tests
/// give them replies without a network.
abstract interface class AiTransport {
  /// With [onLine], a reply that streams (server-sent events) is handed
  /// over line by line as it arrives, and still returned whole at the end.
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  });
}

typedef AddressLookup = Future<List<InternetAddress>> Function(String host);

/// The headers a provider request may carry. Anything else, the server's
/// password, a Cloudflare Access token or a cookie above all, is refused
/// before a connection is made.
const _allowedHeaders = {
  'accept',
  'anthropic-beta',
  'anthropic-version',
  'authorization',
  'content-type',
  'x-api-key',
  // Gemini's own API takes its key here, not as a bearer token.
  'x-goog-api-key',
};

/// Replies larger than this are not a provider's answer to one request.
const _maxReply = 8 * 1024 * 1024;

/// The app's second network client, apart from the server's. It talks to
/// the one provider host it was made for and nothing else: it follows no
/// redirect, carries only the headers above, refuses plain `http` outside
/// the home network, and, when the user chose "local only", connects only
/// to an address inside the home, judged by the address the name resolves
/// to, not by how the name looks.
final class AiHttp implements AiTransport {
  AiHttp(this.endpoint, {AddressLookup? lookup})
    : _lookup = lookup ?? InternetAddress.lookup;

  final AiEndpoint endpoint;
  final AddressLookup _lookup;

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    _checkTarget(request);
    final plain = request.uri.isScheme('http');
    if (plain && !looksLikeHomeName(request.uri.host)) {
      throw AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.plainHttpOutsideHome,
      );
    }
    final stay = endpoint.localOnly || request.localOnly
        ? AiBlockedBy.localOnly
        : request.homeOnly
        ? AiBlockedBy.privateClip
        : plain
        ? AiBlockedBy.plainHttpOutsideHome
        : null;
    final client = HttpClient()
      ..findProxy = ((_) => 'DIRECT')
      ..connectionTimeout = endpoint.connectTimeout
      ..userAgent = 'MeTube-AI'
      ..connectionFactory = (uri, _, _) => _connect(uri, stay);
    var sent = false;
    HttpClientRequest? open;
    final cancelled = cancel?.whenCancelled.then((_) => open?.abort());
    try {
      open = await client.openUrl(request.method, request.uri);
      open.followRedirects = false;
      open.persistentConnection = false;
      request.headers.forEach(open.headers.set);
      final body = request.body;
      if (body != null) open.add(utf8.encode(body));
      sent = true;
      final reply = await open.close().timeout(endpoint.replyTimeout);
      final streams =
          onLine != null &&
          reply.statusCode == 200 &&
          reply.headers.contentType?.mimeType == 'text/event-stream';
      // A stream may run long; what must not run long is the silence
      // between two of its events.
      final text = streams
          ? await _readLines(reply, endpoint.replyTimeout, onLine)
          : await _read(reply).timeout(endpoint.replyTimeout);
      if (reply.isRedirect || reply.statusCode ~/ 100 == 3) {
        throw AiFailure(AiFailureKind.notAProvider, status: reply.statusCode);
      }
      return AiHttpResponse(
        status: reply.statusCode,
        body: text,
        contentType: reply.headers.contentType?.mimeType,
        retryAfter: _retryAfter(reply.headers.value('retry-after')),
        requestId:
            reply.headers.value('request-id') ??
            reply.headers.value('x-request-id'),
      );
    } on _Blocked catch (b) {
      throw AiFailure(AiFailureKind.blockedBySetting, blockedBy: b.by);
    } on AiFailure {
      rethrow;
    } on Object catch (e) {
      if (cancel?.isCancelled ?? false) {
        throw AiFailure(AiFailureKind.cancelled, sent: sent);
      }
      throw _transportFailure(e, sent);
    } finally {
      unawaited(cancelled?.catchError((_) {}));
      client.close(force: true);
    }
  }

  void _checkTarget(AiHttpRequest r) {
    final u = r.uri, base = endpoint.base;
    if (u.scheme != base.scheme || u.host != base.host || u.port != base.port) {
      throw AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.otherHost,
      );
    }
    if (u.hasQuery || u.userInfo.isNotEmpty) {
      throw ArgumentError('A provider request carries its key in a header.');
    }
    for (final name in r.headers.keys) {
      final n = name.toLowerCase();
      if (!_allowedHeaders.contains(n)) {
        throw ArgumentError('Header $name is not sent to a provider.');
      }
      if (n == 'authorization' &&
          !r.headers[name]!.toLowerCase().startsWith('bearer ')) {
        throw ArgumentError('Only a bearer key goes to a provider.');
      }
    }
  }

  /// Resolves the host itself and connects to an address it checked, so a
  /// name cannot be resolved to one address for the check and another for
  /// the connection.
  ///
  /// With [stayHome], only an address inside the home is used, and none
  /// found stops the request for that reason before anything is sent.
  Future<ConnectionTask<Socket>> _connect(
    Uri uri,
    AiBlockedBy? stayHome,
  ) async {
    final literal = InternetAddress.tryParse(uri.host);
    var candidates = literal != null ? [literal] : await _lookup(uri.host);
    if (stayHome != null) {
      candidates = candidates.where(isHomeAddress).toList();
      if (candidates.isEmpty) throw _Blocked(stayHome);
    }
    if (candidates.isEmpty) {
      throw SocketException('No address for ${uri.host}');
    }
    final address = candidates.first;
    final port = uri.port;
    if (uri.isScheme('https')) {
      // The address keeps the name it was looked up by, and the
      // certificate is checked against that name. There is no way to accept
      // a certificate that fails the check.
      return SecureSocket.startConnect(address, port);
    }
    return Socket.startConnect(address, port);
  }

  static Future<String> _read(HttpClientResponse reply) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in reply) {
      bytes.add(chunk);
      if (bytes.length > _maxReply) {
        throw AiFailure(
          AiFailureKind.malformed,
          status: reply.statusCode,
          code: 'reply_too_large',
        );
      }
    }
    return utf8.decode(bytes.takeBytes(), allowMalformed: true);
  }

  static Future<String> _readLines(
    HttpClientResponse reply,
    Duration silence,
    void Function(String) onLine,
  ) async {
    final all = StringBuffer();
    final lines = reply
        .timeout(silence)
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter());
    await for (final line in lines) {
      all.writeln(line);
      if (all.length > _maxReply) {
        throw AiFailure(
          AiFailureKind.malformed,
          status: reply.statusCode,
          code: 'reply_too_large',
          sent: true,
        );
      }
      onLine(line);
    }
    return all.toString();
  }

  static Duration? _retryAfter(String? value) {
    if (value == null) return null;
    final seconds = double.tryParse(value.trim());
    if (seconds != null) {
      return Duration(milliseconds: (seconds * 1000).round());
    }
    try {
      final at = HttpDate.parse(value);
      final d = at.difference(DateTime.now());
      return d.isNegative ? Duration.zero : d;
    } on FormatException {
      return null;
    }
  }

  AiFailure _transportFailure(Object e, bool sent) {
    final timedOut = e is TimeoutException;
    if (endpoint.local && sent && timedOut) {
      // A local program queues a request for a model too big for the
      // machine instead of refusing it, so the wait simply runs out.
      return AiFailure(AiFailureKind.localModelTooBig, sent: true);
    }
    if (sent && (timedOut || e is HttpException)) {
      return AiFailure(AiFailureKind.cutAfterSend, sent: true, code: _code(e));
    }
    return AiFailure(AiFailureKind.unreachable, sent: sent, code: _code(e));
  }

  static String _code(Object e) => switch (e) {
    HandshakeException() || TlsException() => 'certificate',
    TimeoutException() => 'timeout',
    SocketException() => 'connection',
    _ => e.runtimeType.toString(),
  };
}

final class _Blocked implements Exception {
  const _Blocked(this.by);
  final AiBlockedBy by;
}
