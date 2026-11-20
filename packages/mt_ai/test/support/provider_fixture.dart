import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/provider.dart';

/// A real provider reply saved in `test/fixtures/providers`, as the
/// transport hands it to an adapter. Captured from DeepSeek and from
/// Ollama on the owner's network, keys and addresses removed.
AiHttpResponse providerReply(String name) {
  final json = jsonDecode(
    File('test/fixtures/providers/$name.json').readAsStringSync(),
  ) as Map<String, Object?>;
  return AiHttpResponse(
    status: json['status'] as int,
    body: json['body'] as String,
    contentType: (json['contentType'] as String?)?.split(';').first,
  );
}

/// A reply written in a test, for what could not be captured live: a
/// provider's documented error shapes.
AiHttpResponse reply(
  int status,
  Object body, {
  String contentType = 'application/json',
  Duration? retryAfter,
}) => AiHttpResponse(
  status: status,
  body: body is String ? body : jsonEncode(body),
  contentType: contentType,
  retryAfter: retryAfter,
);

/// Hands back the replies it was given, in order, and keeps the requests.
final class FakeTransport implements AiTransport {
  FakeTransport(this.replies);

  final List<AiHttpResponse> replies;
  final sent = <AiHttpRequest>[];

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent.add(request);
    final r = replies.removeAt(0);
    if (onLine != null && r.contentType == 'text/event-stream') {
      r.body.split('\n').forEach(onLine);
    }
    return r;
  }

  Map<String, Object?> get lastBody =>
      jsonDecode(sent.last.body!) as Map<String, Object?>;
}

/// The failure [run] ends in.
Future<AiFailure> failureOf(Future<Object?> Function() run) async {
  try {
    await run();
  } on AiFailure catch (f) {
    return f;
  }
  throw StateError('expected an AiFailure');
}
