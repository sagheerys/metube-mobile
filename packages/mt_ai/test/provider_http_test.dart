import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/provider.dart';
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

/// The network client against a real server on this machine: what reaches
/// the server, and what never does.
void main() {
  late HttpServer server;
  late List<HttpRequest> seen;
  late FutureOr<void> Function(HttpRequest) answer;

  setUp(() async {
    seen = [];
    answer = (r) => r.response
      ..headers.contentType = ContentType.json
      ..write('{"ok": true}');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      seen.add(r);
      try {
        await utf8.decodeStream(r);
        await answer(r);
        await r.response.close();
      } on Object {
        // The client went away on purpose: a timeout, a cancel, a cap.
      }
    });
  });
  tearDown(() => server.close(force: true));

  AiEndpoint endpoint({
    String host = '127.0.0.1',
    bool localOnly = false,
    bool local = false,
    String scheme = 'http',
    Duration? replyTimeout,
  }) => AiEndpoint.parse(
    '$scheme://$host:${server.port}',
    protocol: AiProtocol.openAiCompatible,
    localOnly: localOnly,
    local: local,
    replyTimeout: replyTimeout,
  );

  AiHttpRequest post(AiEndpoint e, {Map<String, String> headers = const {}}) =>
      AiHttpRequest('POST', e.chatUri, headers: headers, body: '{"x": 1}');

  test('a request to its own host, with its own headers only', () async {
    final e = endpoint();
    final r = await AiHttp(e).send(
      post(
        e,
        headers: {
          'content-type': 'application/json',
          'authorization': 'Bearer sk-test0000aaaa1111',
        },
      ),
    );
    expect(r.status, 200);
    expect(seen.single.uri.path, '/v1/chat/completions');
    expect(
      seen.single.headers.value('authorization'),
      'Bearer sk-test0000aaaa1111',
    );
    expect(seen.single.headers.value('cookie'), isNull);
  });

  test("the server's password and access tokens are refused before "
      'connecting', () async {
    final e = endpoint();
    for (final h in [
      {'authorization': 'Basic dXNlcjpwYXNz'},
      {'CF-Access-Client-Id': 'id.access'},
      {'CF-Access-Client-Secret': 's3cr3t'},
      {'cookie': 'CF_Authorization=abc'},
      {'x-metube': '1'},
    ]) {
      await expectLater(
        AiHttp(e).send(post(e, headers: h)),
        throwsArgumentError,
        reason: '$h',
      );
    }
    expect(seen, isEmpty);
  });

  test('another host, or a key in the address, never leaves', () async {
    final e = endpoint();
    final other = AiHttpRequest(
      'POST',
      Uri.parse('http://127.0.0.2:${server.port}/v1/chat/completions'),
    );
    final f = await failureOf(() => AiHttp(e).send(other));
    expect(f.blockedBy, AiBlockedBy.otherHost);
    await expectLater(
      AiHttp(e).send(
        AiHttpRequest(
          'GET',
          e.modelsUri.replace(query: 'key=sk-test0000aaaa1111'),
        ),
      ),
      throwsArgumentError,
    );
    expect(seen, isEmpty);
  });

  test('a redirect is not followed', () async {
    answer = (r) => r.response
      ..statusCode = 302
      ..headers.set('location', 'https://elsewhere.example/steal');
    final e = endpoint();
    final f = await failureOf(() => AiHttp(e).send(post(e)));
    expect(f.kind, AiFailureKind.notAProvider);
    expect(seen, hasLength(1));
  });

  test('plain http to a name outside the home is refused unsent', () async {
    final e = endpoint(host: 'provider.example.com');
    var looked = false;
    final f = await failureOf(
      () => AiHttp(
        e,
        lookup: (_) async {
          looked = true;
          return [InternetAddress.loopbackIPv4];
        },
      ).send(post(e)),
    );
    expect(f.blockedBy, AiBlockedBy.plainHttpOutsideHome);
    expect(looked, isFalse);
    expect(seen, isEmpty);
  });

  group('"local only" goes by the address connected to', () {
    test('a home-looking name that resolves outside is refused', () async {
      final e = endpoint(host: 'nas.lan', localOnly: true);
      final f = await failureOf(
        () => AiHttp(
          e,
          lookup: (_) async => [InternetAddress('8.8.8.8')],
        ).send(post(e)),
      );
      expect(f.kind, AiFailureKind.blockedBySetting);
      expect(f.blockedBy, AiBlockedBy.localOnly);
      expect(f.sent, isFalse);
      expect(seen, isEmpty);
    });

    test('of several addresses, only a home one is used', () async {
      final e = endpoint(host: 'nas.lan', localOnly: true);
      final r = await AiHttp(
        e,
        lookup: (_) async => [
          InternetAddress('8.8.8.8'),
          InternetAddress.loopbackIPv4,
        ],
      ).send(post(e));
      expect(r.status, 200);
      expect(seen.single.headers.host, 'nas.lan');
    });
  });

  test('a reply too large to be an answer', () async {
    answer = (r) {
      r.response.headers.contentType = ContentType.json;
      r.response.add(List.filled(9 * 1024 * 1024, 0x20));
    };
    final e = endpoint();
    final f = await failureOf(() => AiHttp(e).send(post(e)));
    expect(f.code, 'reply_too_large');
  });

  test('**the guard**: a streamed reply with no line break is stopped at '
      'the same size, while it still arrives', () async {
    final hold = Completer<void>();
    addTearDown(() => hold.isCompleted ? null : hold.complete());
    answer = (r) async {
      r.response.headers.contentType = ContentType('text', 'event-stream');
      // Past the cap with no line ending, then kept open: nothing would
      // ever hand the client a line to count.
      for (var i = 0; i < 9; i++) {
        r.response.add(List.filled(1024 * 1024, 0x61));
        await r.response.flush();
      }
      await hold.future;
    };
    final e = endpoint(replyTimeout: const Duration(seconds: 3));
    final lines = <String>[];
    final f = await failureOf(() => AiHttp(e).send(post(e), onLine: lines.add));
    expect(f.code, 'reply_too_large');
    expect(f.sent, isTrue);
    expect(lines, isEmpty);
  });

  test('no answer after sending: maybe billed, sent again once', () async {
    final hold = Completer<void>();
    addTearDown(() => hold.isCompleted ? null : hold.complete());
    answer = (_) => hold.future;
    final cloud = endpoint(replyTimeout: const Duration(milliseconds: 300));
    final f = await failureOf(() => AiHttp(cloud).send(post(cloud)));
    expect(f.kind, AiFailureKind.cutAfterSend);
    expect(f.sent, isTrue);
    final local = endpoint(
      local: true,
      replyTimeout: const Duration(milliseconds: 300),
    );
    final g = await failureOf(() => AiHttp(local).send(post(local)));
    expect(g.kind, AiFailureKind.localModelTooBig);
  });

  test('cancelling stops the request', () async {
    final hold = Completer<void>();
    addTearDown(() => hold.isCompleted ? null : hold.complete());
    answer = (_) => hold.future;
    final e = endpoint();
    final cancel = AiCancel();
    final pending = failureOf(() => AiHttp(e).send(post(e), cancel: cancel));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    cancel.cancel();
    expect((await pending).kind, AiFailureKind.cancelled);
  });

  test('nobody listening: unreachable, nothing sent', () async {
    final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = free.port;
    await free.close();
    final e = AiEndpoint.parse(
      'http://127.0.0.1:$port',
      protocol: AiProtocol.openAiCompatible,
    );
    final f = await failureOf(() => AiHttp(e).send(post(e)));
    expect(f.kind, AiFailureKind.unreachable);
    expect(f.sent, isFalse);
  });
}
