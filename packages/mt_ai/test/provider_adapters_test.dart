import 'package:mt_ai/provider.dart';
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

const _key = 'sk-test0000aaaa1111bbbb2222cccc33';

AiProvider _deepseek(
  AiProtocol protocol,
  FakeTransport t, {
  Map<String, Object?> extra = const {},
  AiStructuredOutput structured = AiStructuredOutput.none,
}) {
  final e = AiEndpoint.parse(
    protocol == AiProtocol.anthropic
        ? 'https://api.deepseek.com/anthropic'
        : 'https://api.deepseek.com',
    protocol: protocol,
    extraBody: extra,
    structured: structured,
  );
  return AiProvider(e, key: AiKey(e.host, AiSecret(_key)), transport: t);
}

AiProvider _ollama(FakeTransport t) => AiProvider(
  AiEndpoint.parse(
    'http://192.168.1.20:11434',
    protocol: AiProtocol.openAiCompatible,
    local: true,
  ),
  transport: t,
);

const _ask = AiRequest(
  model: 'deepseek-flash',
  system: 'Label it.',
  user: 'Bread.',
);

void main() {
  group('OpenAI shape, real DeepSeek replies', () {
    Future<AiFailure> fails(String fixture) {
      final t = FakeTransport([providerReply(fixture)]);
      return failureOf(
        () => _deepseek(AiProtocol.openAiCompatible, t).complete(_ask),
      );
    }

    test('an answer: text without its thinking, and the tokens', () async {
      final t = FakeTransport([providerReply('deepseek_openai_full')]);
      final r = await _deepseek(AiProtocol.openAiCompatible, t).complete(_ask);
      expect(readJsonObject(r.text), {
        'tags': ['sourdough baking', 'bread making', 'home baking'],
      });
      expect(r.text, isNot(contains('We need')));
      expect(r.model, 'deepseek-flash');
      expect(r.usage.input, 73);
      expect(r.usage.output, 95);
      expect(r.usage.thinking, 76);
      expect(r.raw, contains('reasoning_content'));
      expect(r.requestId, isNotEmpty);
    });

    test('thinking spent the whole limit: truncated, and says why', () async {
      final f = await fails('deepseek_openai_ok');
      expect(f.kind, AiFailureKind.truncated);
      expect(f.spentOnThinking, isTrue);
      expect(f.sent, isTrue);
    });

    test('a rejected key, its echo kept out of the message', () async {
      final f = await fails('deepseek_openai_bad_key');
      expect(f.kind, AiFailureKind.keyRejected);
      expect(f.kind.queue, AiQueueEffect.stop);
      expect(f.requestId, isNotEmpty, reason: 'DeepSeek hides it in the text');
      expect(f.details, isNot(contains('sk-')));
    });

    test('a model that is not there', () async {
      final f = await fails('deepseek_openai_bad_model');
      expect(f.kind, AiFailureKind.modelUnavailable);
    });

    test('a structured format the provider does not offer is not a model '
        'problem', () async {
      final f = await failureOf(
        () => _deepseek(
          AiProtocol.openAiCompatible,
          FakeTransport([providerReply('deepseek_openai_json_schema')]),
        ).complete(const AiRequest(model: 'deepseek-flash', user: 'x')),
      );
      expect(f.kind, AiFailureKind.unknown);
      expect(f.message, contains('response_format'));
    });

    test(
      'the request: template fields, format, and the key in a header',
      () async {
        final t = FakeTransport([providerReply('deepseek_openai_no_thinking')]);
        final p = _deepseek(
          AiProtocol.openAiCompatible,
          t,
          extra: {
            'thinking': {'type': 'disabled'},
          },
          structured: AiStructuredOutput.jsonObject,
        );
        await p.complete(
          const AiRequest(
            model: 'deepseek-flash',
            user: 'x',
            maxOutputTokens: 200,
            schema: {'type': 'object'},
          ),
        );
        final sent = t.sent.single;
        expect(
          sent.uri.toString(),
          'https://api.deepseek.com/v1/chat/completions',
        );
        expect(sent.headers['authorization'], 'Bearer $_key');
        expect(t.lastBody['thinking'], {'type': 'disabled'});
        expect(t.lastBody['response_format'], {'type': 'json_object'});
        expect(t.lastBody['max_tokens'], 200);
      },
    );

    test('the model list, with its context window', () async {
      final t = FakeTransport([providerReply('deepseek_openai_models')]);
      final models = await _deepseek(AiProtocol.openAiCompatible, t).models();
      expect(models.map((m) => m.id), ['deepseek-flash', 'deepseek-v4-pro']);
      expect(models.first.contextTokens, 1048576);
      expect(t.sent.single.uri.path, '/v1/models');
    });
  });

  test('a key saved for another host is never sent', () async {
    final t = FakeTransport([providerReply('deepseek_openai_full')]);
    final e = AiEndpoint.parse(
      'https://api.other.example',
      protocol: AiProtocol.openAiCompatible,
    );
    final p = AiProvider(
      e,
      key: AiKey('api.deepseek.com', AiSecret(_key)),
      transport: t,
    );
    final f = await failureOf(() => p.complete(_ask));
    expect(f.blockedBy, AiBlockedBy.otherHost);
    expect(t.sent, isEmpty);
  });

  group('Anthropic shape, real DeepSeek replies', () {
    test('an answer: the text block, not the thinking block', () async {
      final t = FakeTransport([providerReply('deepseek_anthropic_full')]);
      final r = await _deepseek(AiProtocol.anthropic, t).complete(_ask);
      expect(readJsonObject(r.text)?['tags'], hasLength(3));
      expect(r.usage.thinking, 49);
      expect(t.sent.single.uri.path, '/anthropic/v1/messages');
      expect(t.sent.single.headers['x-api-key'], _key);
      expect(t.sent.single.headers['anthropic-version'], '2026-10-21');
      expect(t.lastBody['system'], 'Label it.');
    });

    test('max_tokens with only thinking: truncated by thinking', () async {
      final f = await failureOf(
        () => _deepseek(
          AiProtocol.anthropic,
          FakeTransport([providerReply('deepseek_anthropic_max_tokens')]),
        ).complete(_ask),
      );
      expect(f.kind, AiFailureKind.truncated);
      expect(f.spentOnThinking, isTrue);
    });

    test('a rejected key and a missing model', () async {
      for (final (fixture, kind) in [
        ('deepseek_anthropic_bad_key', AiFailureKind.keyRejected),
        ('deepseek_anthropic_bad_model', AiFailureKind.modelUnavailable),
      ]) {
        final f = await failureOf(
          () => _deepseek(
            AiProtocol.anthropic,
            FakeTransport([providerReply(fixture)]),
          ).complete(_ask),
        );
        expect(f.kind, kind, reason: fixture);
      }
    });

    test('the format joins a template output_config instead of replacing '
        'it', () async {
      final t = FakeTransport([
        providerReply('deepseek_anthropic_output_format'),
      ]);
      await _deepseek(
        AiProtocol.anthropic,
        t,
        extra: {
          'output_config': {'effort': 'low'},
        },
        structured: AiStructuredOutput.schema,
      ).complete(
        const AiRequest(model: 'm', user: 'x', schema: {'type': 'object'}),
      );
      expect(t.lastBody['output_config'], {
        'format': {
          'type': 'json_schema',
          'schema': {'type': 'object'},
        },
        'effort': 'low',
      });
      expect(t.lastBody.containsKey('temperature'), isFalse);
    });

    test(
      'no model list on this endpoint: not taken for a provider list',
      () async {
        final f = await failureOf(
          () => _deepseek(
            AiProtocol.anthropic,
            FakeTransport([providerReply('deepseek_anthropic_models')]),
          ).models(),
        );
        expect(f.kind, AiFailureKind.notAProvider);
      },
    );
  });

  group('Ollama on the home network, real replies', () {
    test('an answer in a code fence is still read', () async {
      final t = FakeTransport([providerReply('ollama_openai_ok')]);
      final r = await _ollama(t)
          .complete(const AiRequest(model: 'gemma3:4b', user: 'x'));
      expect(readJsonObject(r.text), {
        'tags': ['sourdough', 'baking', 'bread'],
      });
      expect(t.sent.single.headers.containsKey('authorization'), isFalse);
    });

    test('qwen3 thinks until the limit and answers nothing', () async {
      final f = await failureOf(
        () => _ollama(
          FakeTransport([providerReply('ollama_openai_thinking_length')]),
        ).complete(const AiRequest(model: 'qwen3:4b', user: 'x')),
      );
      expect(f.kind, AiFailureKind.truncated);
      expect(f.spentOnThinking, isTrue);
    });

    test('a model not pulled names the local program', () async {
      final f = await failureOf(
        () => _ollama(
          FakeTransport([providerReply('ollama_openai_missing_model')]),
        ).complete(const AiRequest(model: 'llama-not-pulled:1b', user: 'x')),
      );
      expect(f.kind, AiFailureKind.localModelMissing);
    });

    test('the models pulled', () async {
      final m = await _ollama(FakeTransport([providerReply('ollama_models')]))
          .models();
      expect(m.map((e) => e.id), contains('gemma3:4b'));
    });
  });
}
