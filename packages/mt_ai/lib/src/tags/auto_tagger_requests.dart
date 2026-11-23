part of 'auto_tagger.dart';

/// How a request of either round is put together and sent.
extension _Requests on AutoTagger {
  /// Every name a tag goes by, folded, to its id: the name shown, the
  /// name kept, and its older names.
  Map<String, String> _byName(AutoTagView view) => {
    for (final w in view.words.values) ...{
      for (final a in w.aliases) foldTag(a): w.id,
      foldTag(w.name): w.id,
      foldTag(nameOf(w)): w.id,
    },
  };

  /// [todo] in requests that fit the model: 25 at most, fewer for a local
  /// program with a short context.
  Iterable<List<AutoTagClip>> _batches(
    List<AutoTagClip> todo,
    AutoTagView view,
  ) sync* {
    var size = _batchMax;
    if (contextTokens case final context?) {
      final rules = estimateTokens(
        assignInstructions(
          names: [for (final w in view.words.values) nameOf(w)],
          language: language,
          allowNew: true,
        ),
      );
      final perClip = estimateTokens('x' * autoTagTextChars) ~/ 2 + _outPerClip;
      size = ((context - rules - 400) ~/ perClip).clamp(1, _batchMax);
    }
    for (var i = 0; i < todo.length; i += size) {
      yield todo.sublist(i, i + size > todo.length ? todo.length : i + size);
    }
  }

  /// Sends one request, reads its answer with [read], and counts it, as
  /// a summary's requests are counted.
  Future<T> _ask<T>(
    AiRequest request,
    AiCancel? cancel,
    T Function(String text) read,
  ) async {
    if (cancel?.isCancelled ?? false) throw AiFailure(AiFailureKind.cancelled);
    final host = provider.endpoint.host;
    Future<void> count(String model, AiUsage usage, String outcome) async {
      spent += usage.input + usage.output;
      await ledger?.record(
        task: 'tags',
        host: host,
        model: model,
        usage: usage,
        outcome: outcome,
        estimated: outcome == 'ok' ? request.estimatedInputTokens : null,
      );
    }

    final AiReply reply;
    try {
      reply = await provider.complete(request, cancel: cancel);
    } on AiFailure catch (f) {
      if (f.sent) {
        await count(f.model ?? request.model, const AiUsage(), f.kind.name);
      }
      rethrow;
    }
    try {
      final value = read(reply.text);
      await count(reply.model, reply.usage, 'ok');
      return value;
    } on AiFailure catch (f) {
      await count(reply.model, reply.usage, f.kind.name);
      final kept = badReplies;
      if (f.kind != AiFailureKind.malformed || kept == null) rethrow;
      throw f.withKeptReply(
        await kept.keep(
          task: 'tags',
          model: reply.model,
          why: f.details,
          raw: reply.raw,
        ),
      );
    }
  }
}
