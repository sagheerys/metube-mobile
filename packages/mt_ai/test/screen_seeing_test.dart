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

  test('the cost said before sending grows with the frames', () {
    expect(ScreenSeeing.estimate(24), 24 * ScreenSeeing.tokensPerFrame + 900);
  });
}
