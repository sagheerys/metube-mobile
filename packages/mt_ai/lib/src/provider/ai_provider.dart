import 'package:mt_core/mt_core.dart' show PrivateList;

import 'ai_endpoint.dart';
import 'ai_failure.dart';
import 'ai_http.dart';
import 'ai_reply.dart';
import 'ai_secret.dart';
import 'anthropic_adapter.dart';
import 'openai_adapter.dart';

/// Below this share of the estimate, the input was cut. Estimates run up
/// to half again too high on some tokenisers, never twice.
const _readAtLeast = 0.5;

/// A key as it is saved: with the host it was pasted for. A key is never
/// sent to any other host, so changing a provider's address cannot carry
/// the key to a stranger; the app asks for it again.
final class AiKey {
  AiKey(String host, this.secret) : host = host.toLowerCase();

  final String host;
  final AiSecret secret;

  @override
  String toString() => 'AiKey($host, ****)';
}

/// What the user's privacy settings say at the moment of sending.
final class AiSendRules {
  const AiSendRules({
    this.off = false,
    this.private = PrivateList.empty,
    this.localOnly = false,
    this.capReached = false,
  });

  static const open = AiSendRules();

  /// "Stop all AI": nothing is sent, not even a connection test.
  final bool off;
  final PrivateList private;

  /// "Local only", as it is now: turned on while a job runs, the job's next
  /// request goes nowhere outside the home.
  final bool localOnly;

  /// The month spent the cap the user set. Work is refused before it is
  /// sent; a connection test still goes, since it costs next to nothing
  /// and is how the user checks the provider after raising the cap.
  final bool capReached;
}

/// Reads [AiSendRules] afresh. Called at every send, so a switch turned or
/// a folder set aside after the work was queued still holds.
typedef AiRulesReader = Future<AiSendRules> Function();

/// Takes one line for the diagnostic log per request: what it was for,
/// where it went, which model, how it ended, how long and how many tokens.
/// Never the key, the instructions, the clip's text or the answer.
typedef AiLogLine = void Function(String line, {required bool failed});

/// The one way the apps reach a model: an endpoint, an optional key bound
/// to it, and the adapter for its request shape.
final class AiProvider {
  AiProvider(
    this.endpoint, {
    this.key,
    AiTransport? transport,
    this.rules,
    this.log,
  }) : _transport = transport ?? AiHttp(endpoint);

  final AiEndpoint endpoint;

  /// Prints as stars, like the secret inside it.
  final AiKey? key;
  final AiTransport _transport;

  /// The user's privacy settings; none read as all allowed.
  final AiRulesReader? rules;
  final AiLogLine? log;

  /// [request] as the user's settings let it go: refused when all AI is
  /// stopped, held inside the home when it is about a private clip. The
  /// home check is made on the address connected to, so a private clip
  /// still reaches a program on the home network and nothing else.
  Future<AiRequest> _admit(AiRequest request) async {
    final now = await _checkOn();
    if (now.capReached) {
      throw AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.monthlyCap,
      );
    }
    if (now.localOnly) return request.staysHome(localOnly: true);
    for (final clip in [?request.clip, ...request.clips]) {
      if (now.private.covers(folder: clip.folder, tags: clip.tags)) {
        return request.staysHome();
      }
    }
    return request;
  }

  Future<AiSendRules> _checkOn() async {
    final now = await rules?.call() ?? AiSendRules.open;
    if (now.off) {
      throw AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.aiOff,
      );
    }
    return now;
  }

  /// Whether [clip] is kept inside the home by the settings as they are
  /// now: a batch keeps such clips apart, so one private clip does not
  /// hold the others back.
  Future<bool> keepsHome(AiClipRef clip) async {
    final now = await rules?.call() ?? AiSendRules.open;
    return now.private.covers(folder: clip.folder, tags: clip.tags);
  }

  /// The key for this endpoint. A key saved for another host is refused
  /// before anything is sent.
  AiSecret? get _secret {
    final k = key;
    if (k == null) return null;
    if (k.host != endpoint.host.toLowerCase()) {
      throw AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.otherHost,
      );
    }
    return k.secret;
  }

  Future<AiReply> complete(AiRequest request, {AiCancel? cancel}) =>
      _logged(request, () async {
        final s = _secret;
        final admitted = await _admit(request);
        final reply = await switch (endpoint.protocol) {
          AiProtocol.openAiCompatible => OpenAiAdapter(
            endpoint,
            _transport,
            s,
          ).complete(admitted, cancel: cancel),
          AiProtocol.anthropic => AnthropicAdapter(
            endpoint,
            _transport,
            s,
          ).complete(admitted, cancel: cancel),
        };
        _checkInputRead(request, reply);
        return reply;
      });

  /// A local program cuts a text longer than its context without a word;
  /// the only sign is that it counts far fewer input tokens than were sent.
  void _checkInputRead(AiRequest request, AiReply reply) {
    final expected = request.estimatedInputTokens;
    final read = reply.usage.input;
    if (!endpoint.local || expected == null || read == 0) return;
    if (read < expected * _readAtLeast) {
      throw AiFailure(
        AiFailureKind.localInputCut,
        model: reply.model,
        code: 'read $read of about $expected',
        sent: true,
      );
    }
  }

  /// [complete], with the answer streamed and handed to [onText] as it
  /// comes: for long answers (a translation), which would outlast the wait
  /// for a whole reply.
  Future<AiReply> stream(
    AiRequest request, {
    AiCancel? cancel,
    void Function(String text)? onText,
  }) => _logged(request, () async {
    final s = _secret;
    final admitted = await _admit(request);
    final reply = await switch (endpoint.protocol) {
      AiProtocol.openAiCompatible => OpenAiAdapter(
        endpoint,
        _transport,
        s,
      ).stream(admitted, cancel: cancel, onText: onText),
      AiProtocol.anthropic => AnthropicAdapter(
        endpoint,
        _transport,
        s,
      ).stream(admitted, cancel: cancel, onText: onText),
    };
    _checkInputRead(request, reply);
    return reply;
  });

  /// The models this provider offers, to choose from instead of typing a
  /// name that may have changed.
  Future<List<AiModel>> models({AiCancel? cancel}) => _guard(() async {
    final s = _secret;
    await _checkOn();
    return switch (endpoint.protocol) {
      AiProtocol.openAiCompatible => OpenAiAdapter(
        endpoint,
        _transport,
        s,
      ).models(cancel: cancel),
      AiProtocol.anthropic => AnthropicAdapter(
        endpoint,
        _transport,
        s,
      ).models(cancel: cancel),
    };
  });

  /// [run] under [_guard], with its line written to [log] however it ends.
  Future<AiReply> _logged(
    AiRequest request,
    Future<AiReply> Function() run,
  ) async {
    final watch = Stopwatch()..start();
    try {
      final reply = await _guard(run);
      _line(request, watch, [
        reply.model,
        'ok',
        '${reply.usage.input} in / ${reply.usage.output} out',
        if (reply.requestId case final id?) 'request $id',
      ], failed: false);
      return reply;
    } on AiFailure catch (f) {
      _line(request, watch, [
        if (f.model == null) request.model,
        f.details,
      ], failed: f.kind != AiFailureKind.cancelled);
      rethrow;
    }
  }

  void _line(
    AiRequest request,
    Stopwatch watch,
    List<String> parts, {
    required bool failed,
  }) {
    final out = log;
    if (out == null) return;
    final seconds = (watch.elapsedMilliseconds / 1000).toStringAsFixed(1);
    final line = [
      request.task ?? 'request',
      endpoint.host,
      ...parts,
      '$seconds s',
    ].join(' · ');
    try {
      out(scrubKeys(line, known: key?.secret), failed: failed);
    } on Object {
      // A log that cannot be written must not fail the request it
      // describes: the answer was paid for either way.
    }
  }

  /// Every failure leaves as an [AiFailure] whose text holds no key, so a
  /// failure that is logged or shown cannot carry the key with it.
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AiFailure catch (f, trace) {
      Error.throwWithStackTrace(f.withoutKey(key?.secret), trace);
    } on ArgumentError {
      rethrow;
    } on Object catch (e) {
      throw AiFailure(
        AiFailureKind.unknown,
        message: scrubKeys('$e', known: key?.secret),
      );
    }
  }
}
