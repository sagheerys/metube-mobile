import 'dart:convert';

import 'package:mt_transcripts/mt_transcripts.dart';

import '../provider/ai_errors.dart';
import '../provider/ai_failure.dart';
import '../provider/ai_http.dart';
import '../provider/ai_output.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_reply.dart';
import '../provider/ai_secret.dart';
import '../store/ai_ledger.dart';
import 'clip_hearing.dart';
import 'hear_models.dart';
import 'hear_request.dart';

/// One frame of a clip, as a small JPEG, and the moment it shows.
typedef SeenFrame = ({Duration at, List<int> jpeg});

/// Reads what is written on a clip's screen by sending its frames to
/// Gemini, which sees pictures: Arabic as well as Latin, which the phone's
/// own reader cannot. Sent only when the user asks for this clip, with
/// the same refusals as hearing (all AI stopped, "local only", a private
/// clip), and nothing kept at the provider after the answer.
final class ScreenSeeing {
  ScreenSeeing({
    required this.key,
    required this.transport,
    this.model = Hearing.model,
    this.rules,
    this.ledger,
    this.log,
  });

  final AiKey key;
  final AiTransport transport;
  final String model;
  final AiRulesReader? rules;
  final AiLedger? ledger;
  final AiLogLine? log;

  /// The ledger's name for this work.
  static const task = 'screen';

  /// What the provider counts a picture as, near enough for the line said
  /// before sending. Measured on a real reel (2026-12): 15 frames of 768
  /// pixels were counted as 16,780 tokens in, about 1,060 a picture, four
  /// times the 258 older documentation gives.
  static const tokensPerFrame = 1060;

  /// The most frames sent for one clip: a reel's captions at a second and
  /// a half, and a request well under the provider's limit.
  static const maxFrames = 60;

  /// The tokens [frames] pictures are expected to take, with the
  /// instructions and the answer.
  static int estimate(int frames) => frames * tokensPerFrame + 900;

  /// Refused before anything leaves, as hearing is.
  Future<void> admit(AiClipRef clip) =>
      ClipHearing(key: key, transport: transport, rules: rules).admit(clip);

  /// What is written in [frames], each line from the first frame it shows
  /// in, in time order.
  Future<List<ScreenLine>> see({
    required AiClipRef clip,
    required List<SeenFrame> frames,
    AiCancel? cancel,
  }) async {
    await admit(clip);
    if (frames.isEmpty) return const [];
    final sent = frames.take(maxFrames).toList();
    // As hearing does: a free key is often refused by one model under load
    // while another still answers, so a busy or gone model hands over to
    // the next in the key's list.
    final tried = <String>[];
    var next = model;
    List<String>? names;
    var waited = 0;
    while (true) {
      tried.add(next);
      try {
        return await _seeOnce(next, clip, sent, cancel);
      } on AiFailure catch (f) {
        if (f.kind != AiFailureKind.modelUnavailable) waited++;
        if (!_tryAnother(f) ||
            waited >= Hearing.attempts ||
            (cancel?.isCancelled ?? false)) {
          rethrow;
        }
        try {
          names ??= await ClipHearing(
            key: key,
            transport: transport,
          ).models(cancel);
        } on AiFailure {
          throw f;
        }
        final other = hearingFallbacks(names, tried: tried).firstOrNull;
        if (other == null) rethrow;
        next = other;
      }
    }
  }

  static bool _tryAnother(AiFailure f) => switch (f.kind) {
    AiFailureKind.providerDown ||
    AiFailureKind.modelUnavailable ||
    AiFailureKind.cutAfterSend => true,
    _ => false,
  };

  Future<List<ScreenLine>> _seeOnce(
    String model,
    AiClipRef clip,
    List<SeenFrame> sent,
    AiCancel? cancel,
  ) async {
    // Again before every send: another model is tried while one is busy,
    // and "stop all AI" or the month's limit may have come in between.
    await admit(clip);
    final watch = Stopwatch()..start();
    var usage = const AiUsage();
    try {
      final reply = await transport.send(
        AiHttpRequest(
          'POST',
          Uri.parse('${Hearing.endpoint.base}/interactions'),
          headers: {
            'x-goog-api-key': key.secret.reveal(),
            'content-type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            // Nothing kept at the provider after the answer.
            'store': false,
            'system_instruction': seeingInstructions,
            'input': [
              for (final f in sent) ...[
                {'type': 'text', 'text': 'Frame at ${_clock(f.at)}'},
                {
                  'type': 'image',
                  'data': base64Encode(f.jpeg),
                  'mime_type': 'image/jpeg',
                },
              ],
              {'type': 'text', 'text': 'Write down what is written on screen.'},
            ],
            'response_format': {
              'type': 'text',
              'mime_type': 'application/json',
              'schema': seenSchema,
            },
          }),
        ),
        cancel: cancel,
      );
      final body = checkedBody(reply, Hearing.endpoint, model: model);
      usage = interactionUsage(body['usage']);
      if (body['status'] == 'failed') {
        throw AiFailure(AiFailureKind.refused, model: model, sent: true);
      }
      final lines = readSeen(interactionText(body));
      if (lines == null) {
        throw AiFailure(AiFailureKind.malformed, model: model, sent: true);
      }
      await _count(model, clip, usage, 'ok', watch);
      return lines;
    } on AiFailure catch (f, trace) {
      if (f.sent) await _count(model, clip, usage, _outcome(f), watch);
      Error.throwWithStackTrace(f.withoutKey(key.secret), trace);
    } on Object catch (e) {
      throw AiFailure(
        AiFailureKind.unknown,
        message: scrubKeys('$e', known: key.secret),
      );
    }
  }

  /// The failure's kind, with the provider's status when it gave one, so
  /// the log tells a busy model from a refused request.
  static String _outcome(AiFailure f) =>
      f.status == null ? f.kind.name : '${f.kind.name} ${f.status}';

  Future<void> _count(
    String model,
    AiClipRef clip,
    AiUsage usage,
    String outcome,
    Stopwatch watch,
  ) async {
    final host = Hearing.endpoint.host;
    final seconds = (watch.elapsedMilliseconds / 1000).toStringAsFixed(1);
    try {
      log?.call(
        '$task · $host · $model · $outcome · '
        '${usage.input} in / ${usage.output} out · $seconds s',
        failed: outcome != 'ok',
      );
      await ledger?.record(
        task: task,
        host: host,
        model: model,
        usage: usage,
        outcome: outcome,
        clip: clip.canonicalUrl,
      );
    } on Object {
      // A count that cannot be written must not fail the clip it counts.
    }
  }
}

String _clock(Duration at) {
  final s = at.inSeconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:'
      '${(s % 60).toString().padLeft(2, '0')}';
}

/// The instructions: what is written, never what is shown, and exactly as
/// written, since a link or a command read wrong is worse than none.
const seeingInstructions =
    'You read what is written on the screen of a short video, frame by '
    'frame.\n\nRules:\n'
    '1. Write every line of text written on screen, exactly as written, in '
    'its own language. Never translate, correct or complete it.\n'
    '2. Give each line the time of the first frame it appears in, as MM:SS. '
    'A line still on screen in later frames is written once.\n'
    '3. Keep links, commands, code, names and numbers letter for letter.\n'
    '4. Describe nothing: no people, places or pictures, only writing.\n'
    '5. Leave out the app\'s own buttons, a watermark and a username shown '
    'in every frame.\n'
    '6. If nothing is written, answer with no lines.';

/// The answer's shape.
const seenSchema = {
  'type': 'object',
  'properties': {
    'lines': {
      'type': 'array',
      'items': {
        'type': 'object',
        'properties': {
          'at': {'type': 'string'},
          'text': {'type': 'string'},
        },
        'required': ['at', 'text'],
      },
    },
  },
  'required': ['lines'],
};

/// The lines in [text], an answer of [seenSchema], in time order, or null
/// when it is not one. A line without a readable time, or empty, is left
/// out rather than failing the rest.
List<ScreenLine>? readSeen(String text) {
  final Object? raw;
  try {
    raw = stripHiddenDeep(jsonDecode(text));
  } on FormatException {
    return null;
  }
  if (raw is! Map || raw['lines'] is! List) return null;
  final out = <ScreenLine>[];
  for (final l in raw['lines'] as List) {
    if (l is! Map) continue;
    final at = _parseClock('${l['at'] ?? ''}');
    final words = '${l['text'] ?? ''}'.trim();
    if (at == null || words.isEmpty || words.length > 600) continue;
    out.add(ScreenLine(at, words));
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  return out;
}

Duration? _parseClock(String s) {
  final m = RegExp(r'^(\d{1,3}):([0-5]\d)$').firstMatch(s.trim());
  if (m == null) return null;
  return Duration(minutes: int.parse(m[1]!), seconds: int.parse(m[2]!));
}
