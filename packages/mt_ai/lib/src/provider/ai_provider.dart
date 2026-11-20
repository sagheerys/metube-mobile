import 'ai_endpoint.dart';
import 'ai_failure.dart';
import 'ai_http.dart';
import 'ai_reply.dart';
import 'ai_secret.dart';
import 'anthropic_adapter.dart';
import 'openai_adapter.dart';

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

/// The one way the apps reach a model: an endpoint, an optional key bound
/// to it, and the adapter for its request shape.
final class AiProvider {
  AiProvider(this.endpoint, {this.key, AiTransport? transport})
    : _transport = transport ?? AiHttp(endpoint);

  final AiEndpoint endpoint;

  /// Prints as stars, like the secret inside it.
  final AiKey? key;
  final AiTransport _transport;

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
      _guard(() async {
        final s = _secret;
        return switch (endpoint.protocol) {
          AiProtocol.openAiCompatible => OpenAiAdapter(
            endpoint,
            _transport,
            s,
          ).complete(request, cancel: cancel),
          AiProtocol.anthropic => AnthropicAdapter(
            endpoint,
            _transport,
            s,
          ).complete(request, cancel: cancel),
        };
      });

  /// The models this provider offers, to choose from instead of typing a
  /// name that may have changed.
  Future<List<AiModel>> models({AiCancel? cancel}) => _guard(() async {
    final s = _secret;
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

  /// Every failure leaves as an [AiFailure] whose text holds no key, so a
  /// failure that is logged or shown cannot carry the key with it.
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AiFailure {
      rethrow;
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
