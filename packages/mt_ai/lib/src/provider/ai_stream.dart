import 'dart:convert';

import 'ai_failure.dart';
import 'ai_http.dart';
import 'ai_reply.dart';

/// Builds one whole reply out of a streamed one, line by line, so the
/// checks every reply passes (how it stopped, that it has text) run on the
/// stream too. A stream is complete only when its closing event arrived:
/// one that just stops was cut, and its text is not taken as an answer.
abstract base class StreamAssembler {
  StreamAssembler(this.onText);

  /// Each piece of answer text as it arrives, for a progress view.
  final void Function(String text)? onText;

  final StringBuffer _text = StringBuffer();
  final StringBuffer _thinking = StringBuffer();
  bool _finished = false;
  String? _error;

  bool get finished => _finished;

  /// The data of an error event, to be read like an error reply.
  String? get error => _error;

  /// The reply the stream added up to, in the provider's non-streamed
  /// shape.
  String get body;

  void add(String line) {
    // Comments (`: keep-alive`) and event names carry nothing to read.
    if (!line.startsWith('data:')) return;
    final data = line.substring(5).trim();
    if (data.isEmpty) return;
    if (data == '[DONE]') {
      _finished = true;
      return;
    }
    final Object? json;
    try {
      json = jsonDecode(data);
    } on FormatException {
      return;
    }
    if (json is! Map) return;
    if (json['error'] != null || json['type'] == 'error') {
      _error = data;
      _finished = true;
      return;
    }
    event(json);
  }

  void event(Map<dynamic, dynamic> json);

  void text(Object? piece) {
    if (piece is! String || piece.isEmpty) return;
    _text.write(piece);
    onText?.call(piece);
  }

  void thinking(Object? piece) {
    if (piece is String) _thinking.write(piece);
  }

  void finish() => _finished = true;
}

/// The OpenAI shape: `data:` lines of `choices[0].delta`, the usage in a
/// last chunk of its own, and `[DONE]`.
final class OpenAiStream extends StreamAssembler {
  OpenAiStream([super.onText]);

  String? _id, _model, _finish;
  Object? _usage;

  @override
  void event(Map<dynamic, dynamic> json) {
    _id ??= json['id'] as String?;
    _model ??= json['model'] as String?;
    if (json['usage'] case final Map u) _usage = u;
    final choices = json['choices'];
    if (choices is! List || choices.isEmpty || choices.first is! Map) return;
    final choice = choices.first as Map;
    final delta = choice['delta'];
    if (delta is Map) {
      text(delta['content']);
      thinking(delta['reasoning_content'] ?? delta['reasoning']);
    }
    if (choice['finish_reason'] case final String f) _finish = f;
  }

  @override
  bool get finished => super.finished || _finish != null && _usage != null;

  @override
  String get body => jsonEncode({
    'id': _id,
    'model': _model,
    'choices': [
      {
        'message': {
          'content': _text.toString(),
          'reasoning_content': _thinking.toString(),
        },
        'finish_reason': _finish,
      },
    ],
    'usage': _usage,
  });
}

/// Anthropic's shape: typed events from `message_start` to
/// `message_stop`, with an `error` event possible after a success status.
final class AnthropicStream extends StreamAssembler {
  AnthropicStream([super.onText]);

  String? _id, _model, _stop;
  Object? _stopDetails;
  final Map<String, Object?> _usage = {};
  bool _thought = false;

  @override
  void event(Map<dynamic, dynamic> json) {
    switch (json['type']) {
      case 'message_start':
        final m = json['message'];
        if (m is Map) {
          _id = m['id'] as String?;
          _model = m['model'] as String?;
          if (m['usage'] case final Map u) _usage.addAll(u.cast());
        }
      case 'content_block_start':
        if (json['content_block'] case {'type': 'thinking'}) _thought = true;
      case 'content_block_delta':
        final d = json['delta'];
        if (d is Map && d['type'] == 'text_delta') text(d['text']);
        if (d is Map && d['type'] == 'thinking_delta') {
          _thought = true;
          thinking(d['thinking']);
        }
      case 'message_delta':
        final d = json['delta'];
        if (d is Map) {
          _stop = d['stop_reason'] as String? ?? _stop;
          _stopDetails = d['stop_details'] ?? _stopDetails;
        }
        if (json['usage'] case final Map u) _usage.addAll(u.cast());
      case 'message_stop':
        finish();
    }
  }

  @override
  String get body => jsonEncode({
    'id': _id,
    'type': 'message',
    'model': _model,
    'content': [
      if (_thought) {'type': 'thinking', 'thinking': _thinking.toString()},
      {'type': 'text', 'text': _text.toString()},
    ],
    'stop_reason': _stop,
    'stop_details': _stopDetails,
    'usage': _usage,
  });
}

/// The reply a stream added up to, through the adapter's own [read] and
/// so through every check a whole reply passes. A provider that answered
/// without streaming, or with an error, is read as it is.
AiReply finishStream(
  AiHttpResponse r,
  StreamAssembler s,
  String model,
  AiReply Function(AiHttpResponse r, String model) read,
) {
  if (r.contentType != 'text/event-stream') return read(r, model);
  AiHttpResponse whole(String body) => AiHttpResponse(
    status: r.status,
    body: body,
    contentType: 'application/json',
    requestId: r.requestId,
  );
  if (s.error case final e?) return read(whole(e), model);
  if (!s.finished) {
    throw AiFailure(
      AiFailureKind.cutAfterSend,
      code: 'stream_cut',
      model: model,
      requestId: r.requestId,
      sent: true,
    );
  }
  final reply = read(whole(s.body), model);
  return AiReply(
    text: reply.text,
    model: reply.model,
    usage: reply.usage,
    raw: r.body,
    requestId: reply.requestId,
  );
}
