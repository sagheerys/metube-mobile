import 'dart:convert';

import 'ai_endpoint.dart';
import 'ai_errors.dart';
import 'ai_failure.dart';
import 'ai_http.dart';
import 'ai_output.dart';
import 'ai_reply.dart';
import 'ai_secret.dart';
import 'ai_stream.dart';

/// The API version every request names. The request shape below is the
/// one this version accepts: no sampling parameters, structured output
/// under `output_config`.
const anthropicVersion = '2026-10-21';

/// Requests in Anthropic's Messages shape (`/v1/messages`): Claude's own
/// API, and others that accept the same shape.
final class AnthropicAdapter {
  const AnthropicAdapter(this.endpoint, this.transport, this.key);

  final AiEndpoint endpoint;
  final AiTransport transport;
  final AiSecret? key;

  Map<String, String> get _headers => {
    'content-type': 'application/json',
    'accept': 'application/json',
    'anthropic-version': anthropicVersion,
    if (key case final k? when !k.isEmpty) 'x-api-key': k.reveal(),
  };

  Future<AiReply> complete(AiRequest request, {AiCancel? cancel}) async {
    final r = await transport.send(
      AiHttpRequest(
        'POST',
        endpoint.chatUri,
        headers: _headers,
        homeOnly: request.homeOnly,
        localOnly: request.localOnly,
        body: jsonEncode(_body(request, stream: false)),
      ),
      cancel: cancel,
    );
    return read(r, request.model);
  }

  /// The same request, its answer streamed, for long answers.
  Future<AiReply> stream(
    AiRequest request, {
    AiCancel? cancel,
    void Function(String text)? onText,
  }) async {
    final s = AnthropicStream(onText);
    final r = await transport.send(
      AiHttpRequest(
        'POST',
        endpoint.chatUri,
        headers: _headers,
        homeOnly: request.homeOnly,
        localOnly: request.localOnly,
        body: jsonEncode(_body(request, stream: true)),
      ),
      cancel: cancel,
      onLine: s.add,
    );
    return finishStream(r, s, request.model, read);
  }

  Map<String, Object?> _body(AiRequest request, {required bool stream}) {
    final body = <String, Object?>{
      'model': request.model,
      'max_tokens': request.maxOutputTokens,
      'system': ?request.system,
      'messages': [
        {'role': 'user', 'content': request.user},
      ],
    };
    final schema = request.schema;
    if (schema != null && endpoint.structured == AiStructuredOutput.schema) {
      body['output_config'] = {
        'format': {'type': 'json_schema', 'schema': schema},
      };
    }
    if (stream) body['stream'] = true;
    _merge(body, endpoint.extraBody);
    return body;
  }

  /// A reply, checked in a fixed order: JSON, no error, the stop reason
  /// (a refusal comes back as a success), then that there is text.
  AiReply read(AiHttpResponse r, String model) {
    final json = checkedBody(r, endpoint, model: model);
    final answered = _str(json['model']) ?? model;
    final id = r.requestId ?? _str(json['id']);
    final content = json['content'] is List ? json['content'] as List : null;
    AiFailure fail(AiFailureKind kind, {String? code, bool thinking = false}) =>
        AiFailure(
          kind,
          status: r.status,
          code: code,
          requestId: id,
          model: answered,
          spentOnThinking: thinking,
          sent: true,
        );
    if (content == null || json['type'] != 'message') {
      throw fail(AiFailureKind.notAProvider);
    }
    final stop = _str(json['stop_reason']);
    final blocks = content.whereType<Map>().toList();
    final text = cleanModelText(
      [
        for (final b in blocks)
          if (b['type'] == 'text') '${b['text']}',
      ].join(),
    );
    if (stop == 'refusal') {
      final details = json['stop_details'];
      throw fail(
        AiFailureKind.refused,
        code: details is Map ? _str(details['category']) ?? stop : stop,
      );
    }
    if (stop == 'max_tokens' || stop == 'model_context_window_exceeded') {
      final thought = blocks.any((b) => b['type'] == 'thinking');
      throw fail(
        AiFailureKind.truncated,
        code: stop,
        thinking: text.isEmpty && thought,
      );
    }
    if (text.isEmpty) throw fail(AiFailureKind.malformed, code: 'empty');
    return AiReply(
      text: text,
      model: answered,
      usage: _usage(json['usage']),
      raw: r.body,
      requestId: id,
    );
  }

  Future<List<AiModel>> models({AiCancel? cancel}) async {
    final r = await transport.send(
      AiHttpRequest('GET', endpoint.modelsUri, headers: _headers),
      cancel: cancel,
    );
    final data = checkedBody(r, endpoint, model: '')['data'];
    if (data is! List) {
      throw AiFailure(AiFailureKind.notAProvider, status: r.status, sent: true);
    }
    return [
      for (final m in data.whereType<Map>())
        if (_str(m['id']) case final id?)
          AiModel(id, contextTokens: _int(m['max_input_tokens'])),
    ];
  }
}

/// [extra] laid over [body], one level deep, so a template's
/// `output_config.effort` joins the request's `output_config.format`
/// instead of replacing it.
void _merge(Map<String, Object?> body, Map<String, Object?> extra) {
  extra.forEach((k, v) {
    final mine = body[k];
    if (mine is Map<String, Object?> && v is Map) {
      body[k] = {...mine, ...v.cast<String, Object?>()};
    } else {
      body[k] = v;
    }
  });
}

AiUsage _usage(Object? u) {
  if (u is! Map) return const AiUsage();
  final cacheRead = _int(u['cache_read_input_tokens']) ?? 0;
  final cacheWrite = _int(u['cache_creation_input_tokens']) ?? 0;
  final out = u['output_tokens_details'];
  return AiUsage(
    // Anthropic counts cached input apart from the rest.
    input: (_int(u['input_tokens']) ?? 0) + cacheRead + cacheWrite,
    output: _int(u['output_tokens']) ?? 0,
    cachedInput: cacheRead,
    thinking: _int(out is Map ? out['thinking_tokens'] : null) ?? 0,
  );
}

String? _str(Object? v) => v == null ? null : '$v';
int? _int(Object? v) => v is num ? v.toInt() : null;
