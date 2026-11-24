import 'dart:convert';

import '../provider/ai_endpoint.dart';
import '../provider/ai_errors.dart';
import '../provider/ai_failure.dart';
import '../provider/ai_http.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_reply.dart';
import '../provider/ai_secret.dart';
import '../store/ai_ledger.dart';
import '../card/card_prompt.dart' show languageName;
import 'heard_clip.dart';

/// The provider that hears: Google's Gemini, through its own API. The
/// other providers read text only.
abstract final class Hearing {
  static const address = 'https://generativelanguage.googleapis.com/v1beta';

  /// A stable model the free key reaches (provider's pricing page,
  /// 2026-11-24). The key's own list is read when it is saved, and the
  /// newest Flash there replaces this one if it is gone.
  static const model = 'gemini-3.8-flash';

  /// What one request may carry. The provider takes 20 MB a request
  /// inline, and the file grows by a third as base64; past this, the
  /// request would be refused after the upload was paid for in data.
  static const maxBytes = 14 * 1024 * 1024;

  /// The ledger's name for this work.
  static const task = 'hearing';

  static final endpoint = AiEndpoint.parse(
    address,
    protocol: AiProtocol.openAiCompatible,
    // The clip goes up whole and is heard before a word comes back.
    replyTimeout: const Duration(minutes: 4),
  );
}

/// What a clip file is, by its name, for the provider: `video` or `audio`
/// and its MIME type. Null for a container the provider does not read.
({String kind, String mime})? hearingFormat(String fileName) {
  final ext = fileName.toLowerCase().split('.').last;
  return switch (ext) {
    'mp4' || 'm4v' => (kind: 'video', mime: 'video/mp4'),
    'webm' => (kind: 'video', mime: 'video/webm'),
    'mov' => (kind: 'video', mime: 'video/mov'),
    '3gp' => (kind: 'video', mime: 'video/3gpp'),
    'm4a' => (kind: 'audio', mime: 'audio/m4a'),
    'mp3' => (kind: 'audio', mime: 'audio/mp3'),
    'aac' => (kind: 'audio', mime: 'audio/aac'),
    'ogg' || 'oga' => (kind: 'audio', mime: 'audio/ogg'),
    'opus' => (kind: 'audio', mime: 'audio/opus'),
    'wav' => (kind: 'audio', mime: 'audio/wav'),
    'flac' => (kind: 'audio', mime: 'audio/flac'),
    _ => null,
  };
}

/// The instructions: one request writes down what is said and translates
/// it, so the two share their times and a cut connection cannot leave one
/// without the other.
String hearingInstructions(String to) =>
    [
      'You write down what is said in a short video, and translate it.',
      '',
      'Rules:',
      '1. Listen to the speech. Write each spoken sentence as said, in the '
          'language spoken, with the moment it starts as MM:SS.',
      '2. Translate each sentence into ${languageName(to)}. If the speech '
          'is already in that language, repeat it as the translation.',
      '3. Song lyrics, sound effects and background noise are not speech. '
          'Never describe sounds and never invent words.',
      '4. If nobody speaks, answer with "speech": false and no lines.',
      '5. "language" is the code of the language spoken, such as en or ar.',
      '6. Keep names, numbers, code and web addresses as they are said.',
    ].join('\n');

/// Hears one clip and translates what it says, in one request.
final class ClipHearing {
  ClipHearing({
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

  AiEndpoint get _endpoint => Hearing.endpoint;

  /// Refused before anything leaves: all AI stopped, "local only" (the
  /// provider is never at home), or a private clip.
  Future<void> admit(AiClipRef clip) async {
    final now = await rules?.call() ?? AiSendRules.open;
    final by = now.off
        ? AiBlockedBy.aiOff
        : now.localOnly
        ? AiBlockedBy.localOnly
        : now.private.covers(folder: clip.folder, tags: clip.tags)
        ? AiBlockedBy.privateClip
        : null;
    if (by != null) {
      throw AiFailure(AiFailureKind.blockedBySetting, blockedBy: by);
    }
    if (key.host != _endpoint.host.toLowerCase()) {
      throw AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.otherHost,
      );
    }
  }

  /// Sends [bytes], the clip file named [fileName], and returns what was
  /// heard, translated into [to].
  Future<HeardClip> hear({
    required AiClipRef clip,
    required List<int> bytes,
    required String fileName,
    required String to,
    Duration? length,
    AiCancel? cancel,
  }) async {
    await admit(clip);
    final format = hearingFormat(fileName);
    if (format == null) {
      throw AiFailure(AiFailureKind.inputTooLong, code: 'format');
    }
    if (bytes.length > Hearing.maxBytes) {
      throw AiFailure(AiFailureKind.inputTooLong, code: 'file_too_large');
    }
    final watch = Stopwatch()..start();
    var usage = const AiUsage();
    try {
      final reply = await transport.send(
        AiHttpRequest(
          'POST',
          Uri.parse('${_endpoint.base}/interactions'),
          headers: {
            'x-goog-api-key': key.secret.reveal(),
            'content-type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            // Nothing kept at the provider after the answer.
            'store': false,
            'system_instruction': hearingInstructions(to),
            'input': [
              {
                'type': format.kind,
                'data': base64Encode(bytes),
                'mime_type': format.mime,
              },
              {'type': 'text', 'text': 'Write down and translate this clip.'},
            ],
            'response_format': {
              'type': 'text',
              'mime_type': 'application/json',
              'schema': heardSchema,
            },
          }),
        ),
        cancel: cancel,
      );
      final body = checkedBody(reply, _endpoint, model: model);
      usage = _usage(body['usage']);
      if (body['status'] == 'failed') {
        throw AiFailure(AiFailureKind.refused, model: model, sent: true);
      }
      final heard = readHeard(
        _text(body),
        canonicalUrl: clip.canonicalUrl,
        to: to,
        model: _model(body),
        at: DateTime.now(),
        length: length,
      );
      if (heard == null) {
        throw AiFailure(AiFailureKind.malformed, model: model, sent: true);
      }
      await _count(clip, usage, 'ok', watch);
      return heard;
    } on AiFailure catch (f) {
      if (f.sent) await _count(clip, usage, f.kind.name, watch);
      rethrow;
    } on Object catch (e) {
      throw AiFailure(
        AiFailureKind.unknown,
        message: scrubKeys('$e', known: key.secret),
      );
    }
  }

  /// The model the key reaches: [model] when the key's list has it, else
  /// the newest Flash there. Throws when the key is refused, so saving a
  /// key tests it without spending any of its quota.
  Future<String> check({AiCancel? cancel}) async {
    final reply = await transport.send(
      AiHttpRequest(
        'GET',
        Uri.parse('${_endpoint.base}/models'),
        headers: {'x-goog-api-key': key.secret.reveal()},
      ),
      cancel: cancel,
    );
    final body = checkedBody(reply, _endpoint, model: model);
    final names = [
      for (final m in (body['models'] as List?) ?? const [])
        if (m is Map) '${m['name'] ?? ''}'.replaceFirst('models/', ''),
    ];
    return pickHearingModel(names, preferred: model);
  }

  String _text(Map<String, Object?> body) => [
    for (final step in (body['steps'] as List?) ?? const [])
      if (step is Map && step['type'] == 'model_output')
        for (final c in (step['content'] as List?) ?? const [])
          if (c is Map && c['type'] == 'text') '${c['text'] ?? ''}',
  ].join();

  String _model(Map<String, Object?> body) => switch (body['model']) {
    final String m when m.isNotEmpty => m,
    _ => model,
  };

  static AiUsage _usage(Object? raw) => raw is Map
      ? AiUsage(
          input: (raw['total_input_tokens'] as num?)?.toInt() ?? 0,
          output:
              ((raw['total_output_tokens'] as num?)?.toInt() ?? 0) +
              ((raw['total_thought_tokens'] as num?)?.toInt() ?? 0),
          thinking: (raw['total_thought_tokens'] as num?)?.toInt() ?? 0,
        )
      : const AiUsage();

  Future<void> _count(
    AiClipRef clip,
    AiUsage usage,
    String outcome,
    Stopwatch watch,
  ) async {
    final seconds = (watch.elapsedMilliseconds / 1000).toStringAsFixed(1);
    try {
      log?.call(
        '${Hearing.task} · ${_endpoint.host} · $model · $outcome · '
        '${usage.input} in / ${usage.output} out · $seconds s',
        failed: outcome != 'ok',
      );
      await ledger?.record(
        task: Hearing.task,
        host: _endpoint.host,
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

/// A model's id as a name: `gemini-3.8-flash` as "Gemini 3.8 Flash", for
/// the line under what it heard, on the phone that asked and on the
/// computer the text reaches by sync.
String hearingModelName(String? id) => (id ?? '')
    .split('-')
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

/// [preferred] when [names] has it; else the newest stable Flash among
/// them, by its version number; else [preferred], for the request to say
/// what is wrong.
String pickHearingModel(List<String> names, {required String preferred}) {
  if (names.contains(preferred)) return preferred;
  final flash = RegExp(r'^gemini-(\d+(?:\.\d+)?)-flash$');
  String? best;
  var bestVersion = -1.0;
  for (final n in names) {
    final v = double.tryParse(flash.firstMatch(n)?.group(1) ?? '');
    if (v != null && v > bestVersion) {
      best = n;
      bestVersion = v;
    }
  }
  return best ?? preferred;
}
