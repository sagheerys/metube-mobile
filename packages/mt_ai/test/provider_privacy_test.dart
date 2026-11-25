import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

const _talk = AiClipRef(
  canonicalUrl: 'https://www.youtube.com/watch?v=talk0000000',
  folder: 'Talks',
  tags: ['Work'],
);
const _music = AiClipRef(
  canonicalUrl: 'https://www.youtube.com/watch?v=song0000000',
  folder: 'Music',
);

AiRequest _ask(AiClipRef? clip) =>
    AiRequest(model: 'm', user: 'summarise', clip: clip);

/// The privacy settings at the moment of sending: a private clip never
/// reaches a provider outside the home, and "stop all AI" sends nothing.
void main() {
  group('the real client', () {
    late HttpServer server;
    late List<HttpRequest> seen;

    setUp(() async {
      seen = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) async {
        seen.add(r);
        await utf8.decodeStream(r);
        r.response
          ..headers.contentType = ContentType.json
          ..write('{"ok": true}');
        await r.response.close();
      });
    });
    tearDown(() => server.close(force: true));

    AiHttpRequest post(AiEndpoint e) =>
        AiHttpRequest('POST', e.chatUri, body: '{"x": 1}', homeOnly: true);

    test('**the guard**: a private clip to a provider on the internet is '
        'refused before anything leaves', () async {
      final e = AiEndpoint.parse(
        'https://api.example.com:${server.port}',
        protocol: AiProtocol.openAiCompatible,
      );
      var looked = false;
      final f = await failureOf(
        () => AiHttp(
          e,
          lookup: (_) async {
            looked = true;
            return [InternetAddress('8.8.8.8')];
          },
        ).send(post(e)),
      );
      expect(looked, isTrue, reason: 'judged by the address, not the name');
      expect(f.kind, AiFailureKind.blockedBySetting);
      expect(f.blockedBy, AiBlockedBy.privateClip);
      expect(f.sent, isFalse);
      expect(seen, isEmpty);
    });

    test(
      'a private clip still reaches a program on the home network',
      () async {
        final e = AiEndpoint.parse(
          'http://nas.lan:${server.port}',
          protocol: AiProtocol.openAiCompatible,
        );
        final r = await AiHttp(
          e,
          lookup: (_) async => [InternetAddress.loopbackIPv4],
        ).send(post(e));
        expect(r.status, 200);
        expect(seen, hasLength(1));
      },
    );
  });

  group('the provider', () {
    var rules = const AiSendRules(private: PrivateList(folders: {'Talks'}));
    late FakeTransport transport;

    AiProvider provider() {
      transport = FakeTransport([
        for (var i = 0; i < 3; i++)
          providerReply('deepseek_openai_no_thinking'),
      ]);
      final e = AiTemplates.deepSeek.endpoint();
      return AiProvider(
        e,
        key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
        transport: transport,
        rules: () async => rules,
      );
    }

    setUp(
      () => rules = const AiSendRules(private: PrivateList(folders: {'Talks'})),
    );

    test('**the guard**: a private clip goes out marked to stay home; any '
        'other request goes as it is', () async {
      final p = provider();
      await p.complete(_ask(_talk));
      await p.complete(_ask(_music));
      await p.complete(_ask(null));
      expect(transport.sent.map((r) => r.homeOnly), [true, false, false]);
    });

    test('a private tag is enough', () async {
      rules = const AiSendRules(private: PrivateList(tags: {'Work'}));
      final p = provider();
      await p.complete(_ask(_talk));
      expect(transport.sent.single.homeOnly, isTrue);
    });

    test('read at every send, not when the provider was made', () async {
      final p = provider();
      await p.complete(_ask(_music));
      rules = const AiSendRules(private: PrivateList(folders: {'Music'}));
      await p.complete(_ask(_music));
      expect(transport.sent.map((r) => r.homeOnly), [false, true]);
    });

    test('**the guard**: "stop all AI" sends nothing, not even the model '
        'list', () async {
      final p = provider();
      rules = const AiSendRules(off: true);
      for (final run in [
        () => p.complete(_ask(_music)),
        () => p.stream(_ask(null)),
        p.models,
      ]) {
        final f = await failureOf(run);
        expect(f.blockedBy, AiBlockedBy.aiOff);
        expect(f.sent, isFalse);
      }
      expect(transport.sent, isEmpty);
    });

    test('**the guard**: a month at its cap sends no work, but the model '
        'list still answers, to check the provider after raising it', () async {
      final p = provider();
      rules = const AiSendRules(capReached: true);
      for (final run in [
        () => p.complete(_ask(_music)),
        () => p.stream(_ask(null)),
      ]) {
        final f = await failureOf(run);
        expect(f.blockedBy, AiBlockedBy.monthlyCap);
        expect(f.sent, isFalse);
      }
      expect(transport.sent, isEmpty);
      try {
        await p.models();
      } on AiFailure catch (f) {
        expect(f.blockedBy, isNot(AiBlockedBy.monthlyCap));
      }
      expect(transport.sent, hasLength(1), reason: 'the model list went');
    });
  });
}
