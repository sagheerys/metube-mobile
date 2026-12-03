import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

void main() {
  group('templates', () {
    test('every template parses, and a cloud one is https', () {
      for (final t in AiTemplates.all.where((t) => !t.custom)) {
        final e = t.endpoint();
        if (!t.local) {
          expect(e.base.scheme, 'https', reason: t.id);
          expect(t.keysPage?.scheme, 'https', reason: t.id);
        }
      }
      expect(AiTemplates.byId('ollama')!.local, isTrue);
      expect(AiTemplates.byId('nope'), isNull);
    });

    test('DeepSeek turns its thinking off, as measured', () {
      final e = AiTemplates.deepSeek.endpoint();
      expect(e.extraBody['thinking'], {'type': 'disabled'});
      expect(e.structured, AiStructuredOutput.jsonObject);
    });

    test("a key pasted into another provider's template is noticed", () {
      expect(AiTemplates.anthropic.looksForeign('sk-proj-abc'), isTrue);
      expect(AiTemplates.anthropic.looksForeign('sk-ant-api03-abc'), isFalse);
      expect(AiTemplates.gemini.looksForeign('AIzaSyAbc'), isFalse);
      // AI Studio's new keys: a Gemini key, not another provider's.
      expect(AiTemplates.gemini.looksForeign('AQ.Ab8RN6Jx01'), isFalse);
      expect(AiTemplates.gemini.looksForeign('sk-abc'), isTrue);
    });
  });

  group('the saved provider', () {
    final saved = AiProviderSettings(
      templateId: 'ollama',
      address: 'http://192.168.2.87:11434',
      addedAt: DateTime.utc(2026, 11, 20),
      localOnly: true,
      models: const {AiTask.summary: 'gemma3:4b'},
      contextTokens: 4096,
      check: AiCheck(at: DateTime.utc(2026, 11, 20), passed: true, models: 3),
    );

    test('round-trips', () {
      final back = AiProviderSettings.decode(saved.encode())!;
      expect(back.templateId, 'ollama');
      expect(back.localOnly, isTrue);
      expect(back.models[AiTask.summary], 'gemma3:4b');
      expect(back.contextTokens, 4096);
      expect(back.check!.models, 3);
      expect(back.endpoint.local, isTrue);
      expect(back.endpoint.localOnly, isTrue);
      expect(back.endpoint.host, '192.168.2.87');
    });

    test('a task without its own model takes the one there is', () {
      expect(saved.modelFor(AiTask.tags), 'gemma3:4b');
    });

    test('**the guard**: questions without a model of their own take the '
        "summary's, not whichever model comes first", () {
      final two = AiProviderSettings(
        templateId: 'ollama',
        address: 'http://192.168.2.87:11434',
        addedAt: DateTime.utc(2026, 11, 29),
        models: const {AiTask.tags: 'gemma3:4b', AiTask.summary: 'qwen3:14b'},
      );
      expect(two.modelFor(AiTask.questions), 'qwen3:14b');
      expect(
        AiTemplates.anthropic.models[AiTask.questions],
        'claude-sonnet-5-5',
      );
      expect(AiTask.chosenAtSetup, isNot(contains(AiTask.questions)));
    });

    test('**the guard**: a private clip is said to stay home before '
        'anything starts only for a provider at a home address', () {
      expect(saved.looksHome, isTrue);
      final online = AiProviderSettings(
        templateId: 'deepseek',
        address: 'https://api.deepseek.com',
        addedAt: DateTime.utc(2026, 11, 20),
      );
      expect(online.looksHome, isFalse);
      // A local program's template at an address on the internet goes out.
      final far = AiProviderSettings(
        templateId: 'ollama',
        address: 'http://ollama.example.com:11434',
        addedAt: DateTime.utc(2026, 11, 20),
      );
      expect(far.looksHome, isFalse);
    });

    test('**the guard**: a local program template aimed at a server on '
        'the internet is not local, so no screen says the text stays home '
        'and the limits hold', () {
      final far = AiProviderSettings(
        templateId: 'ollama',
        address: 'https://ollama.some-vps.example',
        addedAt: DateTime.utc(2026, 12, 3),
      );
      expect(far.local, isFalse);
      expect(far.endpoint.local, isFalse);
      expect(far.policy, AiPolicy.unchecked);
      final home = AiProviderSettings(
        templateId: 'lmstudio',
        address: 'http://192.168.2.87:1234',
        addedAt: DateTime.utc(2026, 12, 3),
      );
      expect(home.local, isTrue);
      expect(home.endpoint.local, isTrue);
      expect(home.policy, AiPolicy.local);
    });

    test('damaged settings read as no provider', () {
      for (final bad in [null, '', '{', '[]', '{"template": 1}']) {
        expect(AiProviderSettings.decode(bad), isNull, reason: bad);
      }
    });

    test('the key never follows another host', () {
      final stored = encodeStoredKey(
        'api.deepseek.com',
        AiSecret('sk-test0000aaaa1111'),
      );
      expect(
        decodeStoredKey(stored, 'api.deepseek.com')!.secret.reveal(),
        'sk-test0000aaaa1111',
      );
      expect(decodeStoredKey(stored, 'api.other.example'), isNull);
      expect(decodeStoredKey('sk-no-host', 'api.deepseek.com'), isNull);
    });
  });

  group('the connection test, on real replies', () {
    AiProvider deepseek(List<AiHttpResponse> replies) {
      final e = AiTemplates.deepSeek.endpoint();
      return AiProvider(
        e,
        key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
        transport: FakeTransport(replies),
      );
    }

    test('passes: list, key, models, JSON', () async {
      final r = await testConnection(
        deepseek([
          providerReply('deepseek_openai_models'),
          providerReply('deepseek_openai_no_thinking'),
        ]),
      );
      expect(r.passed, isTrue);
      expect(r.lines.map((l) => l.step), AiCheckStep.values);
      expect(r.models, hasLength(2));
    });

    test('a rejected key stops at the key', () async {
      final r = await testConnection(
        deepseek([providerReply('deepseek_openai_bad_key')]),
      );
      expect(r.passed, isFalse);
      expect(r.stoppedAt, AiCheckStep.key);
      expect(r.failure!.kind, AiFailureKind.keyRejected);
    });

    test('a thinking model that spent its answer fails the JSON step, said '
        'why', () async {
      final r = await testConnection(
        deepseek([
          providerReply('deepseek_openai_models'),
          providerReply('deepseek_openai_length'),
        ]),
      );
      expect(r.stoppedAt, AiCheckStep.structured);
      expect(r.failure!.spentOnThinking, isTrue);
    });

    test('a local program with no model pulled', () async {
      final r = await testConnection(
        AiProvider(
          AiTemplates.ollama.endpoint(),
          transport: FakeTransport([
            reply(200, {'object': 'list', 'data': []}),
          ]),
        ),
      );
      expect(r.stoppedAt, AiCheckStep.models);
      expect(r.failure!.kind, AiFailureKind.localModelMissing);
    });

    test('nobody at the address', () async {
      final r = await testConnection(
        AiProvider(
          AiTemplates.ollama.endpoint(),
          transport: FakeTransport([
            reply(200, '<html>router</html>', contentType: 'text/html'),
          ]),
        ),
      );
      expect(r.stoppedAt, AiCheckStep.reach);
    });

    test(
      'no model list on the Anthropic path: goes on with the named model',
      () async {
        final e = AiEndpoint.parse(
          'https://api.deepseek.com/anthropic',
          protocol: AiProtocol.anthropic,
        );
        final r = await testConnection(
          AiProvider(
            e,
            key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
            transport: FakeTransport([
              providerReply('deepseek_anthropic_models'),
              providerReply('deepseek_anthropic_no_thinking'),
            ]),
          ),
          model: 'deepseek-flash',
        );
        expect(r.passed, isTrue);
      },
    );
  });
}
