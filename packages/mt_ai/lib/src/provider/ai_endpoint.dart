/// The two request shapes a provider can speak. Most services, and every
/// local program (Ollama, LM Studio, llama.cpp), accept the OpenAI shape;
/// Claude's own API, and some others that copy it, accept Anthropic's.
enum AiProtocol { openAiCompatible, anthropic }

/// How a provider can be held to a JSON answer.
enum AiStructuredOutput {
  /// The answer must match a JSON schema the request sends.
  schema,

  /// The answer is some JSON object, its shape asked for in the prompt.
  jsonObject,

  /// Nothing is enforced; the answer is read leniently.
  none,
}

/// Why an address cannot be used as a provider.
enum AiAddressProblem { notAnAddress, notWeb, credentialsInAddress, query }

/// A provider address the user saved: where requests go, and what that
/// provider accepts. Built only from what the user typed or from a fixed
/// template, never from a link, a file or a reply.
final class AiEndpoint {
  AiEndpoint._({
    required this.protocol,
    required this.base,
    required this.local,
    required this.localOnly,
    required this.structured,
    required this.extraBody,
    required this.connectTimeout,
    required this.replyTimeout,
  });

  /// [address] as typed, normalised: a trailing slash, the full request
  /// path pasted by mistake, or a missing `/v1` are all forgiven. Throws
  /// [AiAddressError] for an address that cannot be a provider.
  factory AiEndpoint.parse(
    String address, {
    required AiProtocol protocol,
    bool local = false,
    bool localOnly = false,
    AiStructuredOutput structured = AiStructuredOutput.none,
    Map<String, Object?> extraBody = const {},
    Duration? connectTimeout,
    Duration? replyTimeout,
  }) {
    final uri = Uri.tryParse(address.trim());
    if (uri == null || uri.host.isEmpty) {
      throw const AiAddressError(AiAddressProblem.notAnAddress);
    }
    if (!uri.isScheme('http') && !uri.isScheme('https')) {
      throw const AiAddressError(AiAddressProblem.notWeb);
    }
    if (uri.userInfo.isNotEmpty) {
      throw const AiAddressError(AiAddressProblem.credentialsInAddress);
    }
    // A key belongs in a header. An address with a query is refused, so a
    // key pasted into it never travels in the request line or a log.
    if (uri.hasQuery || uri.hasFragment) {
      throw const AiAddressError(AiAddressProblem.query);
    }
    return AiEndpoint._(
      protocol: protocol,
      base: uri.replace(path: _basePath(uri.path, protocol)),
      local: local,
      localOnly: localOnly,
      structured: structured,
      extraBody: Map.unmodifiable(extraBody),
      // A local program loads its model on the first request, which took
      // about a minute on a 4 GB card; a cloud reply comes in seconds.
      connectTimeout: connectTimeout ?? Duration(seconds: local ? 5 : 15),
      replyTimeout: replyTimeout ?? Duration(seconds: local ? 600 : 180),
    );
  }

  final AiProtocol protocol;

  /// Scheme, host, port and the provider's base path, with no slash at the
  /// end: `https://api.deepseek.com/v1`, `http://192.168.1.20:11434/v1`.
  final Uri base;

  /// A program the user runs on their own machines (Ollama, LM Studio):
  /// longer waits, and errors that name "your local program".
  final bool local;

  /// The user's promise that nothing leaves the home network: checked
  /// against the address actually connected to, not against the name.
  final bool localOnly;

  final AiStructuredOutput structured;

  /// Fields the provider's template adds to every chat request, such as a
  /// switch that turns a reasoning model's thinking off.
  final Map<String, Object?> extraBody;

  final Duration connectTimeout;
  final Duration replyTimeout;

  String get host => base.host;

  Uri get chatUri => _join(
    protocol == AiProtocol.anthropic ? '/v1/messages' : '/chat/completions',
  );

  Uri get modelsUri =>
      _join(protocol == AiProtocol.anthropic ? '/v1/models' : '/models');

  /// An address on this provider's host, under its base path.
  Uri _join(String tail) => base.replace(path: '${base.path}$tail');

  static String _basePath(String path, AiProtocol protocol) {
    var p = path.replaceAll(RegExp(r'/+$'), '');
    for (final tail in const [
      '/chat/completions',
      '/completions',
      '/v1/messages',
      '/messages',
      '/models',
    ]) {
      if (p.endsWith(tail)) {
        p = p.substring(0, p.length - tail.length);
        break;
      }
    }
    if (protocol == AiProtocol.anthropic) {
      // The version is part of the request path the adapter adds.
      return p.endsWith('/v1') ? p.substring(0, p.length - 3) : p;
    }
    // A bare host (`http://localhost:11434`) means the usual `/v1`. A path
    // of its own (Gemini's `/v1beta/openai`) is the provider's and stays.
    return p.isEmpty ? '/v1' : p;
  }
}

/// An address the user typed that cannot be used as a provider.
final class AiAddressError implements Exception {
  const AiAddressError(this.problem);

  final AiAddressProblem problem;

  @override
  String toString() => 'AiAddressError(${problem.name})';
}
