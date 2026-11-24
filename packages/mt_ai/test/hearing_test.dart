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
    final heard = await _hearing(_Once(_reply(_sleep))).hear(
      clip: _clip,
      bytes: bytes,
      fileName: 'sleep.mp4',
      to: 'en',
    );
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
      final heard = await _hearing(_Once(_reply(answer))).hear(
        clip: _clip,
        bytes: bytes,
        fileName: 'music.mp4',
        to: 'ar',
      );
      expect(heard.silent, isTrue);
      expect(heard.translated, isNull);
    }
  });

  test('**the guard**: the free key\'s daily limit is told apart from a '
      'refused key', () async {
    final daily = await _failure(
      () => _hearing(
        _Once(_error(429, 'quota_exceeded', 'You exceeded your daily quota.')),
      ).hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar'),
    );
    expect(daily.kind, AiFailureKind.dailyQuota);
    final key = await _failure(
      () => _hearing(
        _Once(_error(401, 'authentication', 'API key not valid.')),
      ).hear(clip: _clip, bytes: bytes, fileName: 'a.mp4', to: 'ar'),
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
      () => _hearing(
        t,
      ).hear(clip: _clip, bytes: bytes, fileName: 'a.mkv', to: 'ar'),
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
    await _hearing(_Once(_reply(_sleep)), ledger: ledger).hear(
      clip: _clip,
      bytes: bytes,
      fileName: 'a.mp4',
      to: 'ar',
    );
    final sent = await ledger.sent();
    expect(sent.single.task, Hearing.task);
    expect(sent.single.input, 2100);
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
