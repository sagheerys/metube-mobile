import 'dart:async';
import 'dart:io';

import 'package:mt_ai/provider.dart';
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

AiProvider _provider(
  AiProtocol protocol,
  AiTransport t, {
  bool local = false,
}) => AiProvider(
  AiEndpoint.parse(
    local
        ? 'http://192.168.1.20:11434'
        : protocol == AiProtocol.anthropic
        ? 'https://api.deepseek.com/anthropic'
        : 'https://api.deepseek.com',
    protocol: protocol,
    local: local,
  ),
  transport: t,
);

const _ask = AiRequest(model: 'deepseek-flash', user: 'Bread.');

/// [r] with its body cut after [lines] lines, as a dropped connection
/// leaves it.
AiHttpResponse _cut(AiHttpResponse r, int lines) => AiHttpResponse(
  status: r.status,
  body: r.body.split('\n').take(lines).join('\n'),
  contentType: r.contentType,
);

void main() {
  group('real streamed replies', () {
    for (final (name, protocol) in [
      ('deepseek_openai_stream', AiProtocol.openAiCompatible),
      ('deepseek_anthropic_stream', AiProtocol.anthropic),
    ]) {
      test('$name: pieces as they come, then the whole answer', () async {
        final pieces = <String>[];
        final t = FakeTransport([providerReply(name)]);
        final r = await _provider(protocol, t).stream(_ask, onText: pieces.add);
        expect(pieces.length, greaterThan(3));
        expect(pieces.join(), r.text);
        expect(readJsonObject(r.text)?['tags'], hasLength(3));
        expect(r.usage.input, 48);
        expect(r.usage.output, greaterThan(0));
        expect(
          r.raw,
          startsWith(protocol == AiProtocol.anthropic ? 'event:' : 'data:'),
        );
        expect(t.lastBody['stream'], isTrue);
      });
    }

    test('Ollama streams too, in a code fence', () async {
      final t = FakeTransport([providerReply('ollama_openai_stream')]);
      final r = await _provider(
        AiProtocol.openAiCompatible,
        t,
        local: true,
      ).stream(const AiRequest(model: 'gemma3:4b', user: 'x'));
      expect(readJsonObject(r.text)?['tags'], isNotEmpty);
      expect(t.lastBody['stream_options'], {'include_usage': true});
    });

    for (final (name, protocol) in [
      ('deepseek_openai_stream_thinking_cut', AiProtocol.openAiCompatible),
      ('deepseek_anthropic_stream_thinking_cut', AiProtocol.anthropic),
    ]) {
      test('$name: thinking used the limit, said as such', () async {
        final f = await failureOf(
          () => _provider(
            protocol,
            FakeTransport([providerReply(name)]),
          ).stream(_ask),
        );
        expect(f.kind, AiFailureKind.truncated);
        expect(f.spentOnThinking, isTrue);
      });
    }
  });

  group('a stream that does not finish', () {
    for (final (name, protocol) in [
      ('deepseek_openai_stream', AiProtocol.openAiCompatible),
      ('deepseek_anthropic_stream', AiProtocol.anthropic),
    ]) {
      test('$name cut midway is not an answer', () async {
        final pieces = <String>[];
        final f = await failureOf(
          () => _provider(
            protocol,
            FakeTransport([_cut(providerReply(name), 20)]),
          ).stream(_ask, onText: pieces.add),
        );
        expect(pieces, isNotEmpty, reason: 'part of it did arrive');
        expect(f.kind, AiFailureKind.cutAfterSend);
        expect(f.kind.retries, 1);
      });
    }

    test('an error event after a success status (Anthropic)', () async {
      final f = await failureOf(
        () => _provider(
          AiProtocol.anthropic,
          FakeTransport([
            reply(
              200,
              'event: message_start\n'
              'data: {"type":"message_start","message":{"id":"m","model":"x",'
              '"usage":{"input_tokens":5}}}\n\n'
              'event: error\n'
              'data: {"type":"error","error":{"type":"overloaded_error",'
              '"message":"Overloaded"}}\n',
              contentType: 'text/event-stream',
            ),
          ]),
        ).stream(_ask),
      );
      expect(f.kind, AiFailureKind.providerDown);
    });

    test('a router that fails midway (OpenRouter)', () async {
      final f = await failureOf(
        () => _provider(
          AiProtocol.openAiCompatible,
          FakeTransport([
            reply(
              200,
              ': OPENROUTER PROCESSING\n\n'
              'data: {"choices":[{"delta":{"content":"par"}}]}\n\n'
              'data: {"error":{"code":502,"message":"Provider disconnected"}}\n',
              contentType: 'text/event-stream',
            ),
          ]),
        ).stream(_ask),
      );
      expect(f.kind, AiFailureKind.providerDown);
    });
  });

  test('a provider that answers whole instead is read as it is', () async {
    final r = await _provider(
      AiProtocol.openAiCompatible,
      FakeTransport([providerReply('deepseek_openai_no_thinking')]),
    ).stream(_ask);
    expect(readJsonObject(r.text), isNotNull);
  });

  group('over the network', () {
    late HttpServer server;
    late Future<void> Function(HttpResponse) write;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) async {
        try {
          r.response
            ..bufferOutput = false
            ..headers.contentType = ContentType('text', 'event-stream');
          await write(r.response);
          await r.response.close();
        } on Object {
          // The client went away on purpose.
        }
      });
    });
    tearDown(() => server.close(force: true));

    AiProvider provider({Duration silence = const Duration(seconds: 10)}) =>
        AiProvider(
          AiEndpoint.parse(
            'http://127.0.0.1:${server.port}',
            protocol: AiProtocol.openAiCompatible,
            replyTimeout: silence,
          ),
        );

    String chunk(String text) =>
        'data: {"model":"m","choices":[{"delta":{"content":"$text"}}]}\n\n';

    test('a long stream is fine while it keeps talking', () async {
      write = (out) async {
        for (var i = 0; i < 6; i++) {
          out.write(chunk('w$i '));
          await out.flush();
          await Future<void>.delayed(const Duration(milliseconds: 150));
        }
        out.write(
          'data: {"model":"m","choices":[{"delta":{},'
          '"finish_reason":"stop"}],"usage":{"prompt_tokens":3,'
          '"completion_tokens":6}}\n\ndata: [DONE]\n\n',
        );
      };
      final pieces = <String>[];
      // Longer in all than the wait allowed between two events.
      final r = await provider(silence: const Duration(milliseconds: 600))
          .stream(_ask, onText: pieces.add);
      expect(pieces, hasLength(6));
      expect(r.text, 'w0 w1 w2 w3 w4 w5');
    });

    test('a stream that falls silent was cut', () async {
      final hold = Completer<void>();
      addTearDown(() => hold.isCompleted ? null : hold.complete());
      write = (out) async {
        out.write(chunk('start'));
        await out.flush();
        await hold.future;
      };
      final f = await failureOf(
        () => provider(silence: const Duration(milliseconds: 300)).stream(_ask),
      );
      expect(f.kind, AiFailureKind.cutAfterSend);
    });
  });
}
