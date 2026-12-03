import 'dart:convert';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show PrivateList;
import 'package:test/test.dart';

final class _Once implements AiTransport {
  _Once(this.reply);

  final AiHttpResponse reply;
  final sent = <AiHttpRequest>[];

  Map<String, Object?> get body =>
      jsonDecode(sent.single.body!) as Map<String, Object?>;

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent.add(request);
    return reply;
  }
}

AiHttpResponse _reply(Object answer) => AiHttpResponse(
  status: 200,
  contentType: 'application/json',
  body: jsonEncode({
    'id': 'v1_test',
    'model': 'gemini-3.8-flash',
    'object': 'interaction',
    'status': 'completed',
    'steps': [
      {
        'type': 'model_output',
        'content': [
          {'type': 'text', 'text': jsonEncode(answer)},
        ],
      },
    ],
    'usage': {'total_input_tokens': 6400, 'total_output_tokens': 120},
  }),
);

ScreenSeeing _seeing(
  AiTransport transport, {
  AiSendRules rules = AiSendRules.open,
}) => ScreenSeeing(
  key: AiKey(
    'generativelanguage.googleapis.com',
    AiSecret('AIzaTest0000aaaa1111bbbb2222'),
  ),
  transport: transport,
  rules: () async => rules,
);

/// Gemini under load: the first model is busy, the key's list is read,
/// and the next model answers.
final class _Busy implements AiTransport {
  final sent = <AiHttpRequest>[];

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent.add(request);
    if (request.method == 'GET') {
      return AiHttpResponse(
        status: 200,
        contentType: 'application/json',
        body: jsonEncode({
          'models': [
            {'name': 'models/gemini-3.8-flash'},
            {'name': 'models/gemini-3.5-flash'},
          ],
        }),
      );
    }
    final model = (jsonDecode(request.body!) as Map)['model'];
    if (model == 'gemini-3.8-flash') {
      return AiHttpResponse(
        status: 503,
        contentType: 'application/json',
        body: jsonEncode({
          'error': {
            'code': 503,
            'message': 'The model is overloaded. Please try again later.',
            'status': 'UNAVAILABLE',
          },
        }),
      );
    }
    return _reply({
      'lines': [
        {'at': '00:01', 'text': 'ادعمكم'},
      ],
    });
  }
}

const _reel = AiClipRef(canonicalUrl: 'https://www.instagram.com/reel/skill1');

final _frames = <SeenFrame>[
  (at: Duration.zero, jpeg: const [0xFF, 0xD8, 0x01]),
  (at: const Duration(seconds: 6), jpeg: const [0xFF, 0xD8, 0x02]),
];

/// Reading a clip's screen by sending its frames to Gemini: what is sent,
/// what comes back, and what is never sent.
void main() {
  test('**the guard**: each frame goes with its time, as a picture, and '
      'nothing is kept at the provider', () async {
    final t = _Once(_reply({'lines': []}));
    await _seeing(t).see(clip: _reel, frames: _frames);
    final input = t.body['input']! as List;
    expect(t.body['store'], isFalse);
    expect(input[0], {'type': 'text', 'text': 'Frame at 00:00'});
    expect(input[1], {
      'type': 'image',
      'data': base64Encode([0xFF, 0xD8, 0x01]),
      'mime_type': 'image/jpeg',
    });
    expect(input[2], {'type': 'text', 'text': 'Frame at 00:06'});
    expect(t.sent.single.headers['x-goog-api-key'], isNotEmpty);
  });

  test('the lines come back in time order, as written, Arabic too', () async {
    final t = _Once(
      _reply({
        'lines': [
          {'at': '00:06', 'text': 'lemomo-ai / lemo-opuscar'},
          {'at': '00:01', 'text': 'علّق «مهارة» وأرسلها لك'},
          {'at': 'soon', 'text': 'no time, left out'},
          {'at': '00:09', 'text': '   '},
        ],
      }),
    );
    final lines = await _seeing(t).see(clip: _reel, frames: _frames);
    expect(
      [for (final l in lines) (l.at.inSeconds, l.text)],
      [(1, 'علّق «مهارة» وأرسلها لك'), (6, 'lemomo-ai / lemo-opuscar')],
    );
  });

  test('**the guard**: a private clip, "local only" or all AI stopped send '
      'nothing at all', () async {
    for (final rules in const [
      AiSendRules(off: true),
      AiSendRules(localOnly: true),
      AiSendRules(private: PrivateList(folders: {'Family'})),
      AiSendRules(capReached: true),
    ]) {
      final t = _Once(_reply({'lines': []}));
      await expectLater(
        _seeing(t, rules: rules).see(
          clip: const AiClipRef(
            canonicalUrl: 'https://www.instagram.com/reel/home1',
            folder: 'Family',
          ),
          frames: _frames,
        ),
        throwsA(isA<AiFailure>()),
      );
      expect(t.sent, isEmpty);
    }
  });

  test(
    'an answer that is not the shape asked for is said, not taken',
    () async {
      final t = _Once(_reply('not lines'));
      await expectLater(
        _seeing(t).see(clip: _reel, frames: _frames),
        throwsA(
          isA<AiFailure>().having(
            (f) => f.kind,
            'kind',
            AiFailureKind.malformed,
          ),
        ),
      );
    },
  );

  test('**the guard**: the key, echoed back in an error, never reaches '
      'the details, whatever its shape', () async {
    const odd = 'mysecret-LAN-key-123456';
    final t = _Once(
      AiHttpResponse(
        status: 400,
        contentType: 'application/json',
        body: jsonEncode({
          'error': {'code': odd, 'message': 'bad key $odd · x'},
        }),
      ),
    );
    final seeing = ScreenSeeing(
      key: AiKey('generativelanguage.googleapis.com', AiSecret(odd)),
      transport: t,
    );
    await expectLater(
      seeing.see(clip: _reel, frames: _frames),
      throwsA(
        isA<AiFailure>()
            .having((f) => f.status, 'status', 400)
            .having((f) => f.details, 'details', isNot(contains('mysecret')))
            .having((f) => f.details, 'details', isNot(contains('LAN-key')))
            .having((f) => f.details, 'details', isNot(contains('123456'))),
      ),
    );
  });

  test('**the guard**: the cost said before sending is the one measured, '
      'not the documentation figure', () {
    expect(ScreenSeeing.estimate(24), 24 * ScreenSeeing.tokensPerFrame + 900);
    // 15 frames of a real reel were counted as 16,780 tokens in.
    expect(ScreenSeeing.estimate(15), inInclusiveRange(15000, 19000));
  });

  test('**the guard**: a busy model hands the frames to the next one in '
      'the key list, and the log says which and why', () async {
    final t = _Busy();
    final logged = <String>[];
    final lines = await ScreenSeeing(
      key: AiKey(
        'generativelanguage.googleapis.com',
        AiSecret('AIzaTest0000aaaa1111bbbb2222'),
      ),
      transport: t,
      log: (line, {required failed}) => logged.add(line),
    ).see(clip: _reel, frames: _frames);
    expect(lines.single.text, 'ادعمكم');
    final posted = [
      for (final r in t.sent)
        if (r.method == 'POST') (jsonDecode(r.body!) as Map)['model'],
    ];
    expect(posted, ['gemini-3.8-flash', 'gemini-3.5-flash']);
    expect(logged.first, contains('providerDown 503'));
  });
}
