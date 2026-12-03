import 'dart:convert';

import '../provider/ai_endpoint.dart';
import '../provider/ai_errors.dart';
import '../provider/ai_failure.dart';
import '../provider/ai_http.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_reply.dart';
import '../provider/ai_secret.dart';
import '../store/ai_ledger.dart';
import 'hear_models.dart';
import 'hear_request.dart';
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

  /// Busy models asked for one clip at most: the chosen one, then others
  /// from the key's list. Models that are gone are passed over freely.
  static const attempts = 3;

  static final endpoint = endpointFor(null);

  /// The endpoint for a clip of [length]: the whole answer comes back at
  /// once, after the model has written every line, so a longer clip is
  /// waited for longer.
  static AiEndpoint endpointFor(Duration? length) => AiEndpoint.parse(
    address,
    protocol: AiProtocol.openAiCompatible,
    replyTimeout: replyTimeoutFor(length),
  );

  /// Two minutes, and ten seconds more for each minute of the clip.
  /// Measured 2026-11-24: 30 s of sound answered in 16-52 s, 17 minutes
  /// in 118 s. A busy model has been seen to hold a request without a
  /// word; waiting far past this only delays the next model.
  static Duration replyTimeoutFor(Duration? length) =>
      Duration(seconds: 120 + 10 * (length?.inMinutes ?? 0));
}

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
  /// provider is never at home), a private clip, or the month's limit
  /// reached. Asked again before every send, since one hearing may send
  /// the clip several times (another model, a second pass) and the user
  /// may stop it all in between.
  Future<void> admit(AiClipRef clip) async {
    final now = await rules?.call() ?? AiSendRules.open;
    final by = now.off
        ? AiBlockedBy.aiOff
        : now.localOnly
        ? AiBlockedBy.localOnly
        : now.private.covers(folder: clip.folder, tags: clip.tags)
        ? AiBlockedBy.privateClip
        : now.capReached
        ? AiBlockedBy.monthlyCap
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
    final first = await _hearAny(clip, bytes, format, to, length, cancel);
    if (!heardLooksCut(first, length)) return first;
    try {
      final again = await _hearAny(clip, bytes, format, to, length, cancel);
      return heardReach(again) > heardReach(first) ? again : first;
    } on AiFailure {
      return first;
    }
  }

  /// One answer, from the chosen model or the next ones while busy.
  Future<HeardClip> _hearAny(
    AiClipRef clip,
    List<int> bytes,
    ({String kind, String mime}) format,
    String to,
    Duration? length,
    AiCancel? cancel,
  ) async {
    final tried = <String>[];
    var next = model;
    List<String>? names;
    // A model gone answers at once, so only a busy one or a silent wait
    // counts against the limit.
    var waited = 0;
    while (true) {
      tried.add(next);
      try {
        return await _hearOnce(next, clip, bytes, format, to, length, cancel);
      } on AiFailure catch (f) {
        if (f.kind != AiFailureKind.modelUnavailable) waited++;
        if (!_tryAnother(f) ||
            waited >= Hearing.attempts ||
            (cancel?.isCancelled ?? false)) {
          rethrow;
        }
        try {
          names ??= await models(cancel);
        } on AiFailure {
          // No list to choose from: the first refusal is the one to say.
          throw f;
        }
        final other = hearingFallbacks(names, tried: tried).firstOrNull;
        if (other == null) rethrow;
        next = other;
      }
    }
  }

  /// Busy, gone, or silent past the wait: another model may answer.
  static bool _tryAnother(AiFailure f) => switch (f.kind) {
    AiFailureKind.providerDown ||
    AiFailureKind.modelUnavailable ||
    AiFailureKind.cutAfterSend => true,
    _ => false,
  };

  Future<HeardClip> _hearOnce(
    String model,
    AiClipRef clip,
    List<int> bytes,
    ({String kind, String mime}) format,
    String to,
    Duration? length,
    AiCancel? cancel,
  ) async {
    await admit(clip);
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
      usage = interactionUsage(body['usage']);
      if (body['status'] == 'failed') {
        throw AiFailure(AiFailureKind.refused, model: model, sent: true);
      }
      final heard = readHeard(
        interactionText(body),
        canonicalUrl: clip.canonicalUrl,
        to: to,
        model: interactionModel(body, model),
        at: DateTime.now(),
        length: length,
      );
      if (heard == null) {
        throw AiFailure(AiFailureKind.malformed, model: model, sent: true);
      }
      await _count(model, clip, usage, 'ok', watch);
      return heard;
    } on AiFailure catch (f, trace) {
      if (f.sent) await _count(model, clip, usage, f.kind.name, watch);
      Error.throwWithStackTrace(f.withoutKey(key.secret), trace);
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
  Future<String> check({AiCancel? cancel}) async =>
      pickHearingModel(await models(cancel), preferred: model);

  /// The models the key reaches, by id.
  Future<List<String>> models(AiCancel? cancel) async {
    final reply = await transport.send(
      AiHttpRequest(
        'GET',
        Uri.parse('${_endpoint.base}/models'),
        headers: {'x-goog-api-key': key.secret.reveal()},
      ),
      cancel: cancel,
    );
    final body = checkedBody(reply, _endpoint, model: model);
    return [
      for (final m in (body['models'] as List?) ?? const [])
        if (m is Map) '${m['name'] ?? ''}'.replaceFirst('models/', ''),
    ];
  }

  Future<void> _count(
    String model,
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
