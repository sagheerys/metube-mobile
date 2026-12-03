import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show PrivateList;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

const _url = 'https://www.instagram.com/reel/sleep000000/';
const _clip = AiClipRef(canonicalUrl: _url);

/// Records what it was sent and hands back one reply.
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

/// Hands back [replies] in turn, and the key's model list to every GET.
final class _Script implements AiTransport {
  _Script(this.replies, {this.models = const []});

  final List<AiHttpResponse> replies;
  final List<String> models;
  final sent = <AiHttpRequest>[];
  var _next = 0;

  /// The model each request for a clip asked for, in order.
  List<String> get asked => [
    for (final r in sent)
      if (r.method == 'POST')
        (jsonDecode(r.body!) as Map<String, Object?>)['model']! as String,
  ];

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
            for (final m in models) {'name': 'models/$m'},
          ],
        }),
      );
    }
    return replies[_next++];
  }
}

/// The provider's reply around [answer], shaped as its reference shows.
AiHttpResponse _reply(Object answer, {String model = 'gemini-3.8-flash'}) =>
    AiHttpResponse(
      status: 200,
      contentType: 'application/json',
      body: jsonEncode({
        'id': 'v1_test',
        'model': model,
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
        'usage': {
          'total_input_tokens': 2100,
          'total_output_tokens': 300,
          'total_thought_tokens': 40,
        },
      }),
    );

AiHttpResponse _error(int status, String code, String message) =>
    AiHttpResponse(
      status: status,
      contentType: 'application/json',
      body: jsonEncode({
        'error': {'code': code, 'message': message},
      }),
    );

/// An invented reel: a coach gives three tips for sleep.
const _sleep = {
  'language': 'en',
  'speech': true,
  'lines': [
    {
      'start': '00:00',
      'text': 'Three things I stopped doing to sleep through the night.',
      'translation': 'ثلاثة أشياء توقفت عنها لأنام الليل كله.',
    },
    {
      'start': '00:06',
      'text': 'First, no phone in bed.',
      'translation': 'أولاً: لا جوال في السرير.',
    },
    {
      'start': '0:14.5',
      'text': 'Second, no coffee after two.',
      'translation': 'ثانياً: لا قهوة بعد الثانية.',
    },
  ],
};

ClipHearing _hearing(
  AiTransport transport, {
  AiSendRules rules = AiSendRules.open,
  AiLedger? ledger,
}) => ClipHearing(
  key: AiKey(
    'generativelanguage.googleapis.com',
    AiSecret('AIzaTest0000aaaa1111bbbb2222'),
  ),
  transport: transport,
  rules: () async => rules,
  ledger: ledger,
);

Future<AiFailure> _failure(Future<void> Function() run) async {
  try {
    await run();
  } on AiFailure catch (f) {
    return f;
  }
  fail('no failure');
}

void main() {
  final bytes = List<int>.filled(1024, 7);

  test('**the guard**: one request carries the clip and asks for the lines '
      'said and translated, and nothing is kept at the provider', () async {
    final t = _Once(_reply(_sleep));
    final heard = await _hearing(t).hear(
      clip: _clip,
      bytes: bytes,
      fileName: 'Reels/sleep.mp4',
      to: 'ar',
      length: const Duration(seconds: 20),
    );
    final r = t.sent.single;
    expect(r.uri.toString(), '${Hearing.address}/interactions');
    expect(r.headers['x-goog-api-key'], startsWith('AIza'));
    expect(t.body['store'], isFalse);
    final video = (t.body['input']! as List).first as Map;
    expect(video['type'], 'video');
    expect(video['mime_type'], 'video/mp4');
    expect(base64Decode(video['data'] as String), bytes);
    expect((t.body['response_format']! as Map)['schema'], heardSchema);
    expect(t.body['system_instruction'], contains('Arabic'));

    expect(heard.said.language, 'en');
    expect(heard.said.isSpeech, isTrue);
    expect(heard.said.approxTiming, isTrue);
    expect(heard.said.model, 'gemini-3.8-flash');
    expect(heard.said.segments, hasLength(3));
    // Each line runs to the next; the last to the clip's end at most.
    expect(heard.said.segments[0].end, const Duration(seconds: 6));
    expect(heard.said.segments[2].start, const Duration(milliseconds: 14500));
    expect(heard.said.segments[2].end, const Duration(milliseconds: 19500));
    final ar = heard.translated!;
    expect(ar.source, Transcript.translation);
    expect(ar.language, 'ar');
    expect(ar.from, 'en');
    expect(ar.approxTiming, isTrue);
    expect(ar.segments[1].text, 'أولاً: لا جوال في السرير.');
    expect(ar.segments[1].start, heard.said.segments[1].start);
  });

  test('a clip already in the language asked for is not translated', () async {
    final heard = await _hearing(_Once(_reply(_sleep)))
        .hear(clip: _clip, bytes: bytes, fileName: 'sleep.mp4', to: 'en');
    expect(heard.translated, isNull);
    expect(heard.said.segments, hasLength(3));
  });

  test('**the guard**: no speech, or only a sign-off, is silent', () async {
    for (final answer in [
      {'language': 'en', 'speech': false, 'lines': <Object>[]},
      {
        'language': 'en',
        'speech': true,
        'lines': [
          {'start': '00:01', 'text': 'Thank you.', 'translation': 'شكراً.'},
        ],
      },
    ]) {
      final heard = await _hearing(_Once(_reply(answer)))
          .hear(clip: _clip, bytes: bytes, fileName: 'music.mp4', to: 'ar');
      expect(heard.silent, isTrue);
      expect(heard.translated, isNull);
    }
  });

  test('**the guard**: the free key\'s daily limit is told apart from a '
      'refused key', () async {
    final daily = await _failure(
      () => _hearing(
        _Once(_error(429, 'quota_exceeded', 'Resource has been exhausted.')),
      ).hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar'),
    );
    expect(daily.kind, AiFailureKind.dailyQuota);
    final key = await _failure(
      () =>
          _hearing(_Once(_error(401, 'authentication', 'API key not valid.')))
              .hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar'),
    );
    expect(key.kind, AiFailureKind.keyRejected);
  });

  test('**the guard**: a file too large, or of a kind the provider does not '
      'read, is refused before anything is sent', () async {
    final t = _Once(_reply(_sleep));
    final big = await _failure(
      () => _hearing(t).hear(
        clip: _clip,
        bytes: List<int>.filled(Hearing.maxBytes + 1, 0),
        fileName: 'long.mp4',
        to: 'ar',
      ),
    );
    expect(big.code, 'file_too_large');
    final mkv = await _failure(
      () =>
          _hearing(t)
              .hear(clip: _clip, bytes: bytes, fileName: 'a.mkv', to: 'ar'),
    );
    expect(mkv.code, 'format');
    expect(t.sent, isEmpty);
  });

  test('**the guard**: AI stopped, "local only" and a private clip send '
      'nothing', () async {
    final t = _Once(_reply(_sleep));
    for (final (rules, by) in [
      (const AiSendRules(off: true), AiBlockedBy.aiOff),
      (const AiSendRules(localOnly: true), AiBlockedBy.localOnly),
      (
        const AiSendRules(private: PrivateList(folders: {'Family'})),
        AiBlockedBy.privateClip,
      ),
      (const AiSendRules(capReached: true), AiBlockedBy.monthlyCap),
    ]) {
      final f = await _failure(
        () => _hearing(t, rules: rules).hear(
          clip: const AiClipRef(canonicalUrl: _url, folder: 'Family'),
          bytes: bytes,
          fileName: 'a.mp4',
          to: 'ar',
        ),
      );
      expect(f.blockedBy, by);
    }
    expect(t.sent, isEmpty);
  });

  test('what was spent is counted under its own task', () async {
    final dir = await Directory.systemTemp.createTemp('hearing_ledger');
    addTearDown(() => dir.delete(recursive: true));
    final ledger = AiLedger(File('${dir.path}/ledger.json'));
    await _hearing(
      _Once(_reply(_sleep)),
      ledger: ledger,
    ).hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar');
    final sent = await ledger.sent();
    expect(sent.single.task, Hearing.task);
    expect(sent.single.input, 2100);
  });

  // The key's list as Google served it on 2026-11-24, where three Flash
  // models were busy and the preview answered.
  const keyModels = [
    'gemini-2.5-flash',
    'gemini-flash-latest',
    'gemini-3-flash-preview',
    'gemini-3.1-flash-lite',
    'gemini-3.1-flash-image',
    'gemini-3.5-flash',
    'gemini-3.5-flash-lite',
  ];
  AiHttpResponse busy(String model) => _error(
    503,
    'service_unavailable',
    '$model is currently experiencing high demand.',
  );

  test('**the guard**: a busy model hands the clip to the next one in the '
      'list of the key, and the text names the one that heard it', () async {
    final t = _Script([
      busy('gemini-3.5-flash'),
      _reply(_sleep, model: 'gemini-2.5-flash'),
    ], models: keyModels);
    final heard = await ClipHearing(
      key: AiKey(Hearing.endpoint.host, AiSecret('AQ.Ab8RN6Jx0123456789')),
      transport: t,
      model: 'gemini-3.5-flash',
    ).hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar');
    expect(t.asked, ['gemini-3.5-flash', 'gemini-2.5-flash']);
    expect(heard.said.model, 'gemini-2.5-flash');
  });

  test('**the guard**: "stop all AI" turned on while a busy model hands '
      'over stops the clip from being sent again', () async {
    final t = _Script([
      busy('gemini-3.5-flash'),
      _reply(_sleep, model: 'gemini-2.5-flash'),
    ], models: keyModels);
    final f = await _failure(
      () => ClipHearing(
        key: AiKey(Hearing.endpoint.host, AiSecret('AQ.Ab8RN6Jx0123456789')),
        transport: t,
        model: 'gemini-3.5-flash',
        // Open until the clip has gone once, then everything stopped.
        rules: () async => AiSendRules(off: t.asked.isNotEmpty),
      ).hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar'),
    );
    expect(f.blockedBy, AiBlockedBy.aiOff);
    expect(t.asked, ['gemini-3.5-flash']);
  });

  test('a model gone for new users is passed over without counting, so the '
      'preview that answers is still reached', () async {
    final t = _Script([
      busy('gemini-3.5-flash'),
      _error(
        404,
        'not_found',
        'This model models/gemini-2.5-flash is no longer available to new '
            'users.',
      ),
      busy('gemini-flash-latest'),
      _reply(_sleep, model: 'gemini-3-flash-preview'),
    ], models: keyModels);
    final heard = await ClipHearing(
      key: AiKey(Hearing.endpoint.host, AiSecret('AQ.Ab8RN6Jx0123456789')),
      transport: t,
      model: 'gemini-3.5-flash',
    ).hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar');
    expect(t.asked, [
      'gemini-3.5-flash',
      'gemini-2.5-flash',
      'gemini-flash-latest',
      'gemini-3-flash-preview',
    ]);
    expect(heard.said.model, 'gemini-3-flash-preview');
  });

  test('the tries stop after three busy models, saying the refusal', () async {
    final t = _Script([for (final m in keyModels) busy(m)], models: keyModels);
    final f = await _failure(
      () => ClipHearing(
        key: AiKey(Hearing.endpoint.host, AiSecret('AQ.Ab8RN6Jx0123456789')),
        transport: t,
        model: 'gemini-3.5-flash',
      ).hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar'),
    );
    expect(t.asked, hasLength(3));
    expect(f.kind, AiFailureKind.providerDown);
  });

  test('a refused key is said at once: no other model is tried', () async {
    final t = _Script([
      _error(401, 'authentication', 'API key not valid'),
    ], models: keyModels);
    final f = await _failure(
      () =>
          _hearing(t)
              .hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar'),
    );
    expect(t.asked, hasLength(1));
    expect(f.kind, AiFailureKind.keyRejected);
  });

  test('the next models: stable Flash newest first, then latest, then '
      'previews, then light ones; never image or speech models', () {
    expect(hearingFallbacks(keyModels, tried: ['gemini-3.5-flash']), [
      'gemini-2.5-flash',
      'gemini-flash-latest',
      'gemini-3-flash-preview',
      'gemini-3.5-flash-lite',
      'gemini-3.1-flash-lite',
    ]);
  });

  test('**the guard**: a long clip is waited for longer, since its whole '
      'answer comes back at once', () {
    expect(Hearing.replyTimeoutFor(null), const Duration(minutes: 2));
    expect(
      Hearing.replyTimeoutFor(const Duration(seconds: 30)),
      const Duration(minutes: 2),
    );
    // The measured 17 minutes answered in 118 s: waited for well past it.
    expect(
      Hearing.replyTimeoutFor(const Duration(minutes: 17)),
      greaterThan(const Duration(seconds: 118 * 2)),
    );
    expect(
      Hearing.endpointFor(const Duration(minutes: 30)).replyTimeout,
      Hearing.replyTimeoutFor(const Duration(minutes: 30)),
    );
  });

  // Lines over the whole of a 17-minute clip, one every 100 s.
  final whole = {
    'language': 'en',
    'speech': true,
    'lines': [
      for (var i = 0; i < 10; i++)
        {
          'start':
              '${(i * 100) ~/ 60}:${((i * 100) % 60).toString().padLeft(2, '0')}',
          'text': 'Line $i.',
          'translation': 'سطر $i.',
        },
    ],
  };
  const long = Duration(minutes: 17);

  test('**the guard**: an answer that stops far short of a long clip is '
      'asked for once more, and the fuller one is kept', () async {
    final t = _Script([_reply(_sleep), _reply(whole)]);
    final heard = await _hearing(t).hear(
      clip: _clip,
      bytes: bytes,
      fileName: 'a.m4a',
      to: 'ar',
      length: long,
    );
    expect(t.asked, hasLength(2));
    expect(heard.said.segments, hasLength(10));
  });

  test('a clip whose speech really ends early answers short twice, and that '
      'answer is kept, not refused', () async {
    final t = _Script([_reply(_sleep), _reply(_sleep)]);
    final heard = await _hearing(t).hear(
      clip: _clip,
      bytes: bytes,
      fileName: 'a.m4a',
      to: 'ar',
      length: long,
    );
    expect(t.asked, hasLength(2));
    expect(heard.said.segments, hasLength(3));
  });

  test('a short clip is never asked twice', () async {
    final t = _Script([_reply(_sleep)]);
    await _hearing(t).hear(
      clip: _clip,
      bytes: bytes,
      fileName: 'a.m4a',
      to: 'ar',
      length: const Duration(minutes: 2),
    );
    expect(t.asked, hasLength(1));
  });

  test('moments are read as models write them', () {
    expect(readMoment('01:15'), const Duration(seconds: 75));
    expect(readMoment('1:02:03'), const Duration(seconds: 3723));
    expect(readMoment('0:04.5'), const Duration(milliseconds: 4500));
    expect(readMoment(12), const Duration(seconds: 12));
    expect(readMoment('soon'), isNull);
    expect(readMoment(''), isNull);
  });

  test('the key\'s own list picks the model when the usual one is gone', () {
    expect(
      pickHearingModel([
        'gemini-3.8-flash',
        'gemini-4-hydrogen',
      ], preferred: 'gemini-3.8-flash'),
      'gemini-3.8-flash',
    );
    expect(
      pickHearingModel([
        'gemini-3.6-flash',
        'gemini-4.1-flash',
        'gemini-4.1-flash-lite',
      ], preferred: 'gemini-3.8-flash'),
      'gemini-4.1-flash',
    );
  });
}
