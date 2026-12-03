import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/provider.dart';
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

void main() {
  group('the key', () {
    const raw = 'sk-test0000aaaa1111bbbb2222cccc33';

    test('prints as stars wherever it ends up', () {
      final s = AiSecret(raw);
      final k = AiKey('api.deepseek.com', s);
      expect('$s', '****');
      expect('$k', isNot(contains(raw)));
      expect('${[s, k]}', isNot(contains('sk-')));
      expect(s.reveal(), raw);
    });

    test('what pasting adds is removed', () {
      for (final pasted in [
        ' $raw\n',
        '"$raw"',
        "'$raw'",
        'Bearer $raw',
        'bearer  $raw ',
        'sk-test0000 aaaa1111bbbb2222cccc33',
      ]) {
        expect(AiSecret(pasted).reveal(), raw, reason: pasted);
      }
    });

    test('every form of a key is scrubbed from text', () {
      final lines = {
        'Your api key: $raw is invalid': raw,
        'x-api-key: $raw': raw,
        '{"x-api-key": "$raw"}': raw,
        'Authorization: Bearer $raw': raw,
        'GET /v1/models?key=AIzaSyA1234567890abcdefghijklmnop': 'AIzaSy',
        'gsk_ABCDEFGHIJKLMNOPQRSTUV rejected': 'gsk_ABC',
        'API key AQ.Ab8RN6Jx0123456789abcdefghijkl not valid': 'Ab8RN6',
        'sk-ant-api03-AbCdEf123456_-xyz': 'AbCdEf',
        'sk-or-v1-0123456789abcdef': '0123456789',
        'key ****abcd invalid': 'abcd',
      };
      lines.forEach((line, secret) {
        expect(scrubKeys(line), isNot(contains(secret)), reason: line);
      });
      expect(
        scrubKeys('my-own-key-1234', known: AiSecret('my-own-key-1234')),
        '****',
      );
      // Ordinary words stay readable.
      expect(scrubKeys('task-runner skipped'), 'task-runner skipped');
    });

    test('a provider message quoting the key never reaches the details', () {
      final f = AiFailure(
        AiFailureKind.keyRejected,
        status: 401,
        message: 'Authentication Fails, Your api key: $raw is invalid. Retry.',
      );
      expect(f.details, isNot(contains('aaaa1111')));
      expect(f.message, endsWith('invalid.'), reason: 'first sentence only');
      expect('$f', isNot(contains('aaaa1111')));
    });

    test('**the guard**: a key of no known shape, echoed by its own server, '
        'never reaches the details', () async {
      const lan = 'mysecret-LAN-key-123456';
      final e = AiEndpoint.parse(
        'http://192.168.1.20:8080',
        protocol: AiProtocol.openAiCompatible,
      );
      Future<AiFailure> echo(String message) => failureOf(
        () => AiProvider(
          e,
          key: AiKey(e.host, AiSecret(lan)),
          transport: FakeTransport([
            AiHttpResponse(
              status: 401,
              contentType: 'application/json',
              requestId: lan,
              body: jsonEncode({
                'error': {'message': message, 'code': lan, 'type': lan},
              }),
            ),
          ]),
        ).complete(const AiRequest(model: 'm', user: 'x')),
      );
      // Short, and long enough that the first-sentence cut splits the key.
      for (final message in ['bad key $lan · x', '${'x' * 190} $lan']) {
        final f = await echo(message);
        expect(f.status, 401, reason: 'the reply was read');
        for (final part in ['mysecret', 'LAN-key', '123456']) {
          expect(f.details, isNot(contains(part)), reason: message);
          expect('$f', isNot(contains(part)), reason: message);
        }
      }
    });
  });

  group('the address', () {
    Uri chat(String a, [AiProtocol p = AiProtocol.openAiCompatible]) =>
        AiEndpoint.parse(a, protocol: p).chatUri;

    test('what users paste ends at the same request path', () {
      for (final a in [
        'https://api.deepseek.com',
        'https://api.deepseek.com/',
        'https://api.deepseek.com/v1',
        'https://api.deepseek.com/v1/chat/completions',
      ]) {
        expect(
          '${chat(a)}',
          'https://api.deepseek.com/v1/chat/completions',
          reason: a,
        );
      }
      expect(
        '${chat('http://192.168.2.87:11434')}',
        'http://192.168.2.87:11434/v1/chat/completions',
      );
      // A provider path of its own is kept.
      expect(
        '${chat('https://generativelanguage.googleapis.com/v1beta/openai/')}',
        'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
      );
    });

    test('the Anthropic shape adds its own version', () {
      const a = AiProtocol.anthropic;
      expect(
        '${chat('https://api.anthropic.com', a)}',
        'https://api.anthropic.com/v1/messages',
      );
      expect(
        '${chat('https://api.anthropic.com/v1/', a)}',
        'https://api.anthropic.com/v1/messages',
      );
      expect(
        '${chat('https://api.deepseek.com/anthropic', a)}',
        'https://api.deepseek.com/anthropic/v1/messages',
      );
    });

    test('an address that cannot be a provider is refused', () {
      for (final (a, problem) in [
        ('', AiAddressProblem.notAnAddress),
        ('api.deepseek.com', AiAddressProblem.notAnAddress),
        ('ftp://host/x', AiAddressProblem.notWeb),
        ('https://user:pass@host', AiAddressProblem.credentialsInAddress),
        ('https://host/v1?key=sk-abc', AiAddressProblem.query),
      ]) {
        expect(
          () => AiEndpoint.parse(a, protocol: AiProtocol.openAiCompatible),
          throwsA(
            isA<AiAddressError>().having((e) => e.problem, 'problem', problem),
          ),
          reason: a,
        );
      }
    });

    test('a local program waits longer than a cloud provider', () {
      final local = AiEndpoint.parse(
        'http://localhost:11434',
        protocol: AiProtocol.openAiCompatible,
        local: true,
      );
      final cloud = AiEndpoint.parse(
        'https://api.deepseek.com',
        protocol: AiProtocol.openAiCompatible,
      );
      expect(local.replyTimeout, greaterThan(cloud.replyTimeout));
      expect(
        local.replyTimeout,
        greaterThan(const Duration(minutes: 1)),
        reason: 'the first load took about a minute on a 4 GB card',
      );
    });
  });

  group('the home network, by address', () {
    test('home and not home', () {
      for (final a in [
        '127.0.0.1',
        '10.1.2.3',
        '172.16.0.1',
        '192.168.2.87',
        '169.254.1.1',
        '100.100.1.1',
        '::1',
        'fd00::1',
        'fe80::1',
        '::ffff:192.168.1.5',
      ]) {
        expect(isHomeAddress(InternetAddress(a)), isTrue, reason: a);
      }
      for (final a in [
        '8.8.8.8',
        '172.32.0.1',
        '100.128.0.1',
        '2001:db8::1',
        '::ffff:8.8.8.8',
        '::',
      ]) {
        expect(isHomeAddress(InternetAddress(a)), isFalse, reason: a);
      }
    });

    test('names only look home; the address decides', () {
      expect(looksLikeHomeName('nas.lan'), isTrue);
      expect(looksLikeHomeName('my-pc'), isTrue);
      expect(looksLikeHomeName('api.deepseek.com'), isFalse);
      expect(looksLikeHomeName('8.8.8.8'), isFalse);
    });
  });

  group('the answer as it is kept', () {
    final rlo = String.fromCharCode(0x202E);
    final zeroWidth = String.fromCharCode(0x200B);
    final isolate = String.fromCharCode(0x2066);

    test('hidden characters and thinking are removed', () {
      expect(cleanModelText('home${rlo}gpj.exe'), 'homegpj.exe');
      expect(cleanModelText('ba${zeroWidth}king $isolate'), 'baking');
      expect(
        cleanModelText('<think>plan it</think>\nThe answer'),
        'The answer',
      );
      expect(cleanModelText('<think>ran out of room'), '');
      expect(cleanModelText('Arabic stays: خبز'), 'Arabic stays: خبز');
      expect(hasHiddenCharacters('a${rlo}b'), isTrue);
    });

    test('JSON is found in a fence, in a sentence, or not at all', () {
      expect(readJsonObject('```json\n{"tags": ["a"]}\n```'), {
        'tags': ['a'],
      });
      expect(readJsonObject('Here you go: {"tags": ["b}"]} Hope it helps.'), {
        'tags': ['b}'],
      });
      expect(readJsonObject('{"tags": ['), isNull);
      expect(readJsonObject('["not", "an", "object"]'), isNull);
      expect(readJsonObject('<think>{"draft": 1}</think>{"final": 2}'), {
        'final': 2,
      });
    });
  });
}
