import 'package:mt_ai/provider.dart';
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

/// Error shapes taken from each provider's documentation, for the cases a
/// live capture could not provoke without spending or waiting: a provider
/// that throws every kind of failure in turn, one test for each row.
void main() {
  Future<AiFailure> fail(
    AiHttpResponse r, {
    AiProtocol protocol = AiProtocol.openAiCompatible,
    bool local = false,
    String model = 'm-1',
  }) {
    final e = AiEndpoint.parse(
      local ? 'http://192.168.1.20:11434' : 'https://api.example.com',
      protocol: protocol,
      local: local,
    );
    return failureOf(
      () => AiProvider(
        e,
        transport: FakeTransport([r]),
      ).complete(AiRequest(model: model, user: 'x')),
    );
  }

  Map<String, Object?> anthropicError(
    String type,
    String message, [
    Map<String, Object?>? details,
  ]) => {
    'type': 'error',
    'error': {'type': type, 'message': message, 'details': ?details},
    'request_id': 'req_011',
  };

  Map<String, Object?> openAiError(
    String code,
    String message, {
    String type = 'invalid_request_error',
  }) => {
    'error': {'message': message, 'type': type, 'code': code},
  };

  Map<String, Object?> choice(Map<String, Object?> message, String finish) => {
    'id': 'c1',
    'model': 'm-1',
    'choices': [
      {'index': 0, 'message': message, 'finish_reason': finish},
    ],
  };

  Map<String, Object?> message(
    List<Object?> content,
    String stop, {
    Map<String, Object?>? stopDetails,
  }) => {
    'id': 'msg_1',
    'type': 'message',
    'model': 'm-1',
    'content': content,
    'stop_reason': stop,
    'stop_details': stopDetails,
  };

  group('Anthropic', () {
    const a = AiProtocol.anthropic;

    test('429 naming a wait: slow down, with the wait', () async {
      final f = await fail(
        reply(
          429,
          anthropicError('rate_limit_error', 'Rate limited.'),
          retryAfter: const Duration(seconds: 40),
        ),
        protocol: a,
      );
      expect(f.kind, AiFailureKind.rateLimited);
      expect(f.retryAfter, const Duration(seconds: 40));
    });

    test('429 naming no wait is the monthly cap: not retried', () async {
      final f = await fail(
        reply(429, anthropicError('rate_limit_error', 'Usage limit reached.')),
        protocol: a,
      );
      expect(f.kind, AiFailureKind.outOfCredit);
      expect(f.kind.retries, 0);
    });

    test('the spend limit code wins over a wait', () async {
      final f = await fail(
        reply(
          429,
          anthropicError('rate_limit_error', 'Limit.', {
            'error_code': 'enforced_spend_limit_reached',
          }),
          retryAfter: const Duration(seconds: 5),
        ),
        protocol: a,
      );
      expect(f.kind, AiFailureKind.outOfCredit);
      expect(f.code, 'enforced_spend_limit_reached');
    });

    test('overloaded, too long, and a low balance', () async {
      for (final (r, kind) in [
        (
          reply(529, anthropicError('overloaded_error', 'Overloaded')),
          AiFailureKind.providerDown,
        ),
        (
          reply(
            400,
            anthropicError(
              'invalid_request_error',
              'prompt is too long: 1200000 tokens > 1000000 maximum',
            ),
          ),
          AiFailureKind.inputTooLong,
        ),
        (
          reply(
            400,
            anthropicError(
              'invalid_request_error',
              'Your credit balance is too low to access the Anthropic API.',
            ),
          ),
          AiFailureKind.outOfCredit,
        ),
        (
          reply(404, anthropicError('not_found_error', 'model: m-1')),
          AiFailureKind.modelUnavailable,
        ),
        (
          reply(403, anthropicError('permission_error', 'Not allowed.')),
          AiFailureKind.keyRejected,
        ),
      ]) {
        expect((await fail(r, protocol: a)).kind, kind, reason: r.body);
      }
    });

    test('a refusal arrives as a success and is read first', () async {
      final f = await fail(
        reply(
          200,
          message(
            [
              {'type': 'text', 'text': 'partial'},
            ],
            'refusal',
            stopDetails: {'type': 'refusal', 'category': 'cyber'},
          ),
        ),
        protocol: a,
      );
      expect(f.kind, AiFailureKind.refused);
      expect(f.code, 'cyber');
      expect(f.kind.queue, AiQueueEffect.carryOn);
    });

    test(
      'a clean stop with no text is a failure, not an empty answer',
      () async {
        final f = await fail(reply(200, message([], 'end_turn')), protocol: a);
        expect(f.kind, AiFailureKind.malformed);
      },
    );
  });

  group('OpenAI and those that copy it', () {
    test('one status, two meanings: credit is not retried', () async {
      final credit = await fail(
        reply(
          429,
          openAiError(
            'insufficient_quota',
            'You exceeded your current quota.',
            type: 'insufficient_quota',
          ),
        ),
      );
      final rate = await fail(
        reply(
          429,
          openAiError(
            'rate_limit_exceeded',
            'Rate limit reached.',
            type: 'requests',
          ),
        ),
      );
      expect(credit.kind, AiFailureKind.outOfCredit);
      expect(rate.kind, AiFailureKind.rateLimited);
    });

    test('a day of free requests used up (Groq)', () async {
      final f = await fail(
        reply(
          429,
          openAiError(
            'rate_limit_exceeded',
            'Rate limit reached on requests per day (RPD): Limit 1000.',
          ),
        ),
      );
      expect(f.kind, AiFailureKind.dailyQuota);
    });

    test('a context too long, a filter, a refusal', () async {
      expect(
        (await fail(
          reply(
            400,
            openAiError(
              'context_length_exceeded',
              "This model's maximum context length is 8192 tokens.",
            ),
          ),
        )).kind,
        AiFailureKind.inputTooLong,
      );
      expect(
        (await fail(reply(200, choice({'content': ''}, 'content_filter'))))
            .kind,
        AiFailureKind.refused,
      );
      expect(
        (await fail(
          reply(
            200,
            choice({'content': null, 'refusal': 'I cannot help.'}, 'stop'),
          ),
        )).kind,
        AiFailureKind.refused,
      );
    });

    test('an empty answer after a clean stop is a failure', () async {
      final f = await fail(reply(200, choice({'content': '  '}, 'stop')));
      expect(f.kind, AiFailureKind.malformed);
    });

    test('DeepSeek out of balance', () async {
      final f = await fail(
        reply(402, {
          'error': {'message': 'Insufficient Balance', 'type': 'unknown_error'},
        }),
      );
      expect(f.kind, AiFailureKind.outOfCredit);
    });

    test(
      'Gemini: an error in a list, a key refused as a bad argument',
      () async {
        final f = await fail(
          reply(400, [
            {
              'error': {
                'code': 400,
                'message': 'API key not valid. Please pass a valid API key.',
                'status': 'INVALID_ARGUMENT',
              },
            },
          ]),
        );
        expect(f.kind, AiFailureKind.keyRejected);
      },
    );

    test('OpenRouter: an upstream failure inside a success', () async {
      final f = await fail(
        reply(200, {
          'error': {'code': 502, 'message': 'Provider returned error'},
        }),
      );
      expect(f.kind, AiFailureKind.providerDown);
      expect(f.status, 502, reason: 'the number inside is the one that counts');
      final stream = await fail(reply(200, choice({'content': 'x'}, 'error')));
      expect(stream.kind, AiFailureKind.providerDown);
    });

    test('the answering model is the one kept', () async {
      final r = await AiProvider(
        AiEndpoint.parse(
          'https://openrouter.example',
          protocol: AiProtocol.openAiCompatible,
        ),
        transport: FakeTransport([
          reply(200, {
            ...choice({'content': 'ok'}, 'stop'),
            'model': 'fallback-model',
          }),
        ]),
      ).complete(const AiRequest(model: 'asked-model', user: 'x'));
      expect(r.model, 'fallback-model');
    });
  });

  group('not a provider', () {
    test('a web page, a gateway page, JSON of another shape', () async {
      final page = await fail(
        reply(200, '<html>Login</html>', contentType: 'text/html'),
      );
      expect(page.kind, AiFailureKind.notAProvider);
      expect(page.kind.queue, AiQueueEffect.stop);
      final gateway = await fail(
        reply(502, '<html>Bad gateway</html>', contentType: 'text/html'),
      );
      expect(gateway.kind, AiFailureKind.providerDown);
      final other = await fail(reply(200, {'hello': 'world'}));
      expect(other.kind, AiFailureKind.notAProvider);
      final path = await fail(reply(404, {'detail': 'Not Found'}));
      expect(path.kind, AiFailureKind.notAProvider);
    });

    test('a local program out of room answers 503', () async {
      final f = await fail(reply(503, {'error': 'server busy'}), local: true);
      expect(f.kind, AiFailureKind.localModelTooBig);
    });
  });

  test('every kind retries three times at most', () {
    for (final k in AiFailureKind.values) {
      expect(k.retries, lessThanOrEqualTo(3), reason: k.name);
    }
    expect(AiFailureKind.cutAfterSend.retries, 1);
  });
}
