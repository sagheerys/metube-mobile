part of 'ai_http.dart';

/// Replies larger than this are not a provider's answer to one request.
const _maxReply = 8 * 1024 * 1024;

/// A whole reply, refused once it passes [_maxReply].
Future<String> _read(HttpClientResponse reply) async {
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in reply) {
    bytes.add(chunk);
    if (bytes.length > _maxReply) {
      throw AiFailure(
        AiFailureKind.malformed,
        status: reply.statusCode,
        code: 'reply_too_large',
      );
    }
  }
  return utf8.decode(bytes.takeBytes(), allowMalformed: true);
}

/// A streamed reply, handed to [onLine] line by line as it arrives.
Future<String> _readLines(
  HttpClientResponse reply,
  Duration silence,
  void Function(String) onLine,
) async {
  final all = StringBuffer();
  var received = 0;
  // Counted as bytes arrive, before the splitter: it holds a line until
  // the line ends, so a reply that never sends a line break would
  // otherwise be held whole in memory, however large it grew.
  final lines = reply
      .timeout(silence)
      .map((chunk) {
        received += chunk.length;
        if (received <= _maxReply) return chunk;
        throw AiFailure(
          AiFailureKind.malformed,
          status: reply.statusCode,
          code: 'reply_too_large',
          sent: true,
        );
      })
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter());
  await for (final line in lines) {
    all.writeln(line);
    onLine(line);
  }
  return all.toString();
}
