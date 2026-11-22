import 'dart:convert';

import 'ai_endpoint.dart';
import 'ai_errors.dart';
import 'ai_failure.dart';
import 'ai_http.dart';
import 'ai_output.dart';
import 'ai_reply.dart';
import 'ai_secret.dart';
import 'ai_stream.dart';

/// Requests in the OpenAI shape (`/chat/completions`), which most services
/// and every local program accept.
final class OpenAiAdapter {
  const OpenAiAdapter(this.endpoint, this.transport, this.key);

  final AiEndpoint endpoint;
  final AiTransport transport;
  final AiSecret? key;

  Map<String, String> get _headers => {
    'content-type': 'application/json',
    'accept': 'application/json',
    if (key case final k? when !k.isEmpty)
      'authorization': 'Bearer ${k.reveal()}',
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

  /// The same request, its answer streamed: for long answers, which would
  /// otherwise outlast the wait for a reply.
  Future<AiReply> stream(
    AiRequest request, {
    AiCancel? cancel,
    void Function(String text)? onText,
  }) async {
    final s = OpenAiStream(onText);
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

  Map<String, Object?> _body(AiRequest request, {required bool stream}) => {
    'model': request.model,
    'messages': [
      if (request.system case final s?) {'role': 'system', 'content': s},
      {'role': 'user', 'content': request.user},
    ],
    'max_tokens': request.maxOutputTokens,
    'stream': stream,
    if (stream) 'stream_options': {'include_usage': true},
    ...?_format(request),
    ...endpoint.extraBody,
  };

  Map<String, Object?>? _format(AiRequest request) {
    final schema = request.schema;
    if (schema == null) return null;
    return switch (endpoint.structured) {
      AiStructuredOutput.schema => {
        'response_format': {
          'type': 'json_schema',
          'json_schema': {
            'name': request.schemaName,
            'strict': true,
            'schema': schema,
          },
        },
      },
      AiStructuredOutput.jsonObject => {
        'response_format': {'type': 'json_object'},
      },
      AiStructuredOutput.none => null,
    };
  }

  /// A reply, checked in a fixed order before its text is read: JSON, no
  /// error in the body, how it stopped, and that there is an answer.
  AiReply read(AiHttpResponse r, String model) {
    final json = checkedBody(r, endpoint, model: model);
    final choices = json['choices'];
    final answered = _str(json['model']) ?? model;
    AiFailure fail(AiFailureKind kind, {String? code, bool thinking = false}) =>
        AiFailure(
          kind,
          status: r.status,
          code: code,
          requestId: r.requestId ?? _str(json['id']),
          model: answered,
          spentOnThinking: thinking,
          sent: true,
        );
    if (choices is! List || choices.isEmpty || choices.first is! Map) {
      throw fail(AiFailureKind.notAProvider);
    }
    final choice = choices.first as Map;
    final message = choice['message'] is Map ? choice['message'] as Map : {};
    final finish = _str(choice['finish_reason']);
    final text = cleanModelText(_content(message['content']));
    final thinking =
        '${message['reasoning_content'] ?? message['reasoning'] ?? ''}'
            .isNotEmpty ||
        RegExp(
          '<think',
          caseSensitive: false,
        ).hasMatch('${message['content']}');
    if (finish == 'content_filter' || _str(message['refusal']) != null) {
      throw fail(AiFailureKind.refused, code: finish ?? 'refusal');
    }
    if (finish == 'length') {
      throw fail(
        AiFailureKind.truncated,
        code: finish,
        thinking: text.isEmpty && thinking,
      );
    }
    if (finish == 'error') throw fail(AiFailureKind.providerDown, code: finish);
    if (text.isEmpty) throw fail(AiFailureKind.malformed, code: 'empty');
    return AiReply(
      text: text,
      model: answered,
      usage: _usage(json['usage']),
      raw: r.body,
      requestId: r.requestId ?? _str(json['id']),
    );
  }

  /// The models the provider offers for chat. Embedding, speech and image
  /// models are left out: chosen by mistake, they answer nothing.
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
        if (_str(m['id']) case final id? when !_notChat.hasMatch(id))
          AiModel(
            id,
            contextTokens: _int(m['context_window'] ?? m['context_length']),
          ),
    ];
  }
}

final _notChat = RegExp(
  r'embed|whisper|tts|transcribe|dall-e|image|moderation|rerank|audio',
  caseSensitive: false,
);

/// The answer text: a string, or a list of parts some providers send.
String _content(Object? c) {
  if (c is String) return c;
  if (c is List) {
    return [
      for (final p in c.whereType<Map>())
        if (p['type'] == 'text' || p['type'] == 'output_text') '${p['text']}',
    ].join();
  }
  return '';
}

AiUsage _usage(Object? u) {
  if (u is! Map) return const AiUsage();
  final inDetails = u['prompt_tokens_details'];
  final outDetails = u['completion_tokens_details'];
  return AiUsage(
    input: _int(u['prompt_tokens']) ?? 0,
    output: _int(u['completion_tokens']) ?? 0,
    // DeepSeek names its cached tokens its own way.
    cachedInput:
        _int(inDetails is Map ? inDetails['cached_tokens'] : null) ??
        _int(u['prompt_cache_hit_tokens']) ??
        0,
    thinking:
        _int(outDetails is Map ? outDetails['reasoning_tokens'] : null) ?? 0,
  );
}

String? _str(Object? v) => v == null ? null : '$v';
int? _int(Object? v) => v is num ? v.toInt() : null;
