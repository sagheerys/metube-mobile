import 'dart:convert';

import 'ai_endpoint.dart';
import 'ai_failure.dart';
import 'ai_http.dart';

/// The body of a reply, parsed, after the first two checks every reply
/// passes: it is JSON, and it carries no error. A provider may put an error
/// in a reply whose status says success (OpenRouter does), so the body is
/// checked whatever the status.
Map<String, Object?> checkedBody(
  AiHttpResponse r,
  AiEndpoint endpoint, {
  required String model,
}) {
  final json = _decode(r.body);
  final looksJson =
      r.contentType == null ||
      r.contentType!.contains('json') ||
      json != null && r.status >= 400;
  if (!looksJson || json == null) {
    // A web page, a router's login portal, or a gateway answering for a
    // provider that is down.
    if (r.status >= 500) throw _failure(r, AiFailureKind.providerDown, model);
    throw _failure(r, AiFailureKind.notAProvider, model);
  }
  final error = _errorOf(json);
  if (error != null || r.status >= 400) {
    throw _classify(r, error ?? const _ProviderError(), endpoint, model);
  }
  if (json is! Map<String, Object?>) {
    throw _failure(r, AiFailureKind.notAProvider, model);
  }
  return json;
}

Object? _decode(String body) {
  try {
    return jsonDecode(body);
  } on FormatException {
    return null;
  }
}

/// A provider's error, read from the shapes they use: `{"error": {...}}`
/// (OpenAI and those that copy it), `{"type": "error", "error": {...}}`
/// (Anthropic), `{"error": "text"}` (Ollama), and a list holding one of
/// these (Gemini).
_ProviderError? _errorOf(Object? json) {
  if (json is List && json.isNotEmpty) return _errorOf(json.first);
  if (json is! Map) return null;
  final e = json['error'];
  if (e is String) return _ProviderError(message: e);
  if (e is! Map) return null;
  final details = e['details'];
  return _ProviderError(
    type: _str(e['type']) ?? _str(e['status']),
    code:
        (details is Map ? _str(details['error_code']) : null) ??
        _str(e['code']),
    message: _str(e['message']),
  );
}

String? _str(Object? v) => v == null ? null : '$v';

final class _ProviderError {
  const _ProviderError({this.type, this.code, this.message});

  final String? type;
  final String? code;
  final String? message;

  /// Type, code and message together, lower-cased, for matching.
  String get all =>
      [type, code, message].whereType<String>().join(' ').toLowerCase();
}

/// The kind of an error reply. The provider's error type and code decide
/// it before the status does: one 429 can mean "slow down" and another "out
/// of money", and only the first may be retried.
AiFailure _classify(
  AiHttpResponse r,
  _ProviderError e,
  AiEndpoint endpoint,
  String model,
) {
  final words = e.all;
  // A router reports its upstream's failure inside a success: the error's
  // own number is then the status that counts.
  final status = r.status < 400
      ? int.tryParse(e.code ?? '') ?? r.status
      : r.status;
  final mentionsModel =
      model.isNotEmpty &&
          (e.message ?? '').toLowerCase().contains(model.toLowerCase()) ||
      words.contains('model_not_found');
  bool has(List<String> any) => any.any(words.contains);

  final AiFailureKind kind;
  if (has([
        'insufficient_quota',
        'billing',
        'credit balance',
        'spend_limit',
        'spend limit',
        'insufficient balance',
        'insufficient_balance',
      ]) ||
      status == 402) {
    kind = AiFailureKind.outOfCredit;
  } else if (status == 401 ||
      has([
        'authentication_error',
        'invalid_api_key',
        'api key not valid',
        'unauthenticated',
      ])) {
    kind = AiFailureKind.keyRejected;
  } else if (status == 403) {
    kind = has(['permission']) && mentionsModel
        ? AiFailureKind.modelUnavailable
        : AiFailureKind.keyRejected;
  } else if (status == 429) {
    kind =
        has(['per day', 'daily', 'requests per day', 'rpd', 'quota_exceeded'])
        ? AiFailureKind.dailyQuota
        // Anthropic answers a monthly spend cap with a 429 that names no
        // wait: retrying it only fails again.
        : endpoint.protocol == AiProtocol.anthropic && r.retryAfter == null
        ? AiFailureKind.outOfCredit
        : AiFailureKind.rateLimited;
  } else if (status == 413 ||
      has([
        'context_length',
        'context length',
        'prompt is too long',
        'maximum context',
        'too many tokens',
        'context window',
      ])) {
    kind = AiFailureKind.inputTooLong;
  } else if (status == 404 && endpoint.local && has(['not found'])) {
    kind = AiFailureKind.localModelMissing;
  } else if ((status == 404 || status == 400) && mentionsModel) {
    kind = AiFailureKind.modelUnavailable;
  } else if (status == 404) {
    kind = AiFailureKind.notAProvider;
  } else if (status == 503 && endpoint.local) {
    kind = AiFailureKind.localModelTooBig;
  } else if (has(['repeat limit'])) {
    // Ollama stops a model writing the same words over and over and
    // answers 500 (measured on 0.40, gemma3:4b): the answer failed, not
    // the program, so it is tried once more, not three times.
    kind = AiFailureKind.malformed;
  } else if (status >= 500 || has(['overloaded'])) {
    kind = AiFailureKind.providerDown;
  } else {
    kind = AiFailureKind.unknown;
  }
  return AiFailure(
    kind,
    status: status,
    code: e.code ?? e.type,
    message: e.message,
    requestId: r.requestId ?? _requestIdIn(e.message),
    retryAfter: r.retryAfter,
    model: model,
    sent: true,
  );
}

AiFailure _failure(AiHttpResponse r, AiFailureKind kind, String model) =>
    AiFailure(
      kind,
      status: r.status,
      requestId: r.requestId,
      model: model,
      sent: true,
    );

/// DeepSeek puts its request id inside the message, not in a header.
String? _requestIdIn(String? message) =>
    RegExp(r'request_id:\s*([\w-]+)').firstMatch(message ?? '')?.group(1);
