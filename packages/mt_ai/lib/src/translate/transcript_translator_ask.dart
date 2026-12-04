part of 'transcript_translator.dart';

/// The requests of one run.
final class _Ask {
  _Ask(
    this.t,
    this.clip,
    this.title,
    this.from,
    this.to,
    this.terms,
    this.cancel,
  );

  final TranscriptTranslator t;
  final AiClipRef clip;
  final String title;
  final String from;
  final String to;
  final List<String> terms;
  final AiCancel? cancel;

  /// Lines [a] to [b] translated, [before] being the lines done so far. An
  /// answer off the numbering is asked again in halves.
  Future<List<String>> part(
    List<String> lines,
    int a,
    int b,
    List<String> before,
  ) async {
    try {
      return await _send(lines.sublist(a, b), a + 1, before);
    } on AiFailure catch (f) {
      if (f.kind != AiFailureKind.malformed ||
          b - a < TranscriptTranslator._minLines * 2) {
        rethrow;
      }
      final middle = (a + b) ~/ 2;
      final left = await part(lines, a, middle, before);
      final right = await part(lines, middle, b, [...before, ...left]);
      return [...left, ...right];
    }
  }

  Future<List<String>> _send(
    List<String> lines,
    int first,
    List<String> before,
  ) async {
    if (cancel?.isCancelled ?? false) {
      throw AiFailure(AiFailureKind.cancelled);
    }
    final system = translateInstructions(
      language: languageName(to),
      from: languageName(from),
      terms: terms,
    );
    final user = translateContent(
      title: title,
      lines: lines,
      first: first,
      context: before.length <= TranscriptTranslator._contextLines
          ? before
          : before.sublist(before.length - TranscriptTranslator._contextLines),
    );
    final text = lines.fold(0, (n, l) => n + estimateTokens(l));
    final request = AiRequest(
      model: t.model,
      system: system,
      user: user,
      maxOutputTokens: (text * 2.5).ceil() + lines.length * 20 + 100,
      schema: translateSchema(lines.length),
      schemaName: 'translation',
      estimatedInputTokens: estimateTokens(system) + estimateTokens(user),
      clip: clip,
      task: 'translation',
    );
    Future<void> count(String model, AiUsage usage, String outcome) async =>
        t.ledger?.record(
          task: 'translation',
          host: t._host,
          model: model,
          usage: usage,
          outcome: outcome,
          clip: clip.canonicalUrl,
          language: from,
          estimated: outcome == 'ok' ? request.estimatedInputTokens : null,
        );
    final AiReply reply;
    try {
      reply = await t.provider.complete(request, cancel: cancel);
    } on AiFailure catch (f) {
      if (f.sent) {
        await count(f.model ?? request.model, const AiUsage(), f.kind.name);
      }
      rethrow;
    }
    // Stopped while the answer was on its way, as when the clip was
    // deleted or AI was stopped: nothing of it is kept.
    if (cancel?.isCancelled ?? false) {
      await count(reply.model, reply.usage, 'ok');
      throw AiFailure(AiFailureKind.cancelled);
    }
    try {
      final out = readTranslatedLines(
        reply.text,
        first: first,
        count: lines.length,
      );
      await count(reply.model, reply.usage, 'ok');
      return out;
    } on AiFailure catch (f) {
      await count(reply.model, reply.usage, f.kind.name);
      final kept = t.badReplies;
      if (f.kind != AiFailureKind.malformed || kept == null) rethrow;
      throw f.withKeptReply(
        await kept.keep(
          task: 'translation',
          model: reply.model,
          why: f.details,
          raw: reply.raw,
        ),
      );
    }
  }
}
