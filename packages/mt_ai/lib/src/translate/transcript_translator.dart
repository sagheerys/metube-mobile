import 'package:mt_transcripts/mt_transcripts.dart';

import '../card/card_prompt.dart' show languageName;
import '../provider/ai_failure.dart';
import '../provider/ai_http.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_reply.dart';
import '../store/ai_bad_replies.dart';
import '../store/ai_ledger.dart';
import '../text/text_pack.dart' show estimateTokens;
import 'translate_check.dart';
import 'translate_prompt.dart';

/// Told after each part: how many of the transcript's lines are done.
typedef TranslateProgress = void Function(int done, int total);

/// What translating a transcript is expected to take, from where a run
/// cut short left it.
final class TranslateEstimate {
  const TranslateEstimate({
    required this.input,
    required this.output,
    required this.parts,
    required this.done,
  });

  final int input;
  final int output;

  /// Requests still to send.
  final int parts;

  /// Lines translated before, by a run that was stopped.
  final int done;

  int get tokens => input + output;
}

/// Translates a clip's transcript into another language, line by line,
/// keeping each line's timing: the result is a transcript of its own,
/// shown on screen and searched like any other.
///
/// It is sent in parts. Each part done is kept beside the store's files, so
/// a run stopped or cut short resumes where it was, and only a whole
/// translation becomes a transcript.
final class TranscriptTranslator {
  TranscriptTranslator({
    required this.provider,
    required this.model,
    this.ledger,
    this.badReplies,
    this.contextTokens,
    this.store,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AiProvider provider;
  final String model;
  final AiLedger? ledger;
  final AiBadReplies? badReplies;

  /// The context the model runs with, for a local program; null for a
  /// provider on the internet.
  final int? contextTokens;

  /// Where parts done are kept; null keeps nothing between runs.
  final TranscriptStore? store;
  final DateTime Function() _clock;

  /// The text of one part on a provider on the internet: small enough that
  /// a model keeps to the numbering, large enough to keep the sense.
  static const _wideRoom = 1500;
  static const _maxLines = 80;

  /// A part that drifted off the numbering is asked again in halves, down
  /// to this many lines.
  static const _minLines = 4;

  /// Lines already translated, sent before each part to keep the sense.
  static const _contextLines = 3;

  String get _host => provider.endpoint.host;

  /// The parts [lines] are sent in, from line [start]: each a range of
  /// line numbers, the end excluded.
  List<(int, int)> partsOf(List<String> lines, {int start = 0}) {
    final rules = estimateTokens(
      translateInstructions(language: 'English', from: 'English'),
    );
    final room = switch (contextTokens) {
      // The answer is about as long as the question, and both must fit.
      final context? => ((context - rules - 400) / 2.4).floor(),
      null => _wideRoom,
    };
    final parts = <(int, int)>[];
    var from = start, tokens = 0;
    for (var i = start; i < lines.length; i++) {
      final cost = estimateTokens(lines[i]) + 3;
      if (i > from && (tokens + cost > room || i - from >= _maxLines)) {
        parts.add((from, i));
        from = i;
        tokens = 0;
      }
      tokens += cost;
    }
    if (from < lines.length) parts.add((from, lines.length));
    return parts;
  }

  /// What translating [source] into [to] is expected to take, corrected
  /// by what the provider counted for its language before.
  Future<TranslateEstimate> estimate(
    Transcript source,
    String to, {
    List<String> terms = const [],
  }) async {
    final lines = [for (final s in source.segments) s.text];
    final done = (await _kept(source, to))?.length ?? 0;
    final parts = partsOf(lines, start: done);
    final rules = estimateTokens(
      translateInstructions(
        language: languageName(to),
        from: languageName(source.language),
        terms: terms,
      ),
    );
    var input = 0, output = 0;
    for (final (a, b) in parts) {
      final text = lines.sublist(a, b).fold(0, (n, l) => n + estimateTokens(l));
      input += rules + 40 + text + (b - a) * 3;
      output += (text * 1.3).ceil() + (b - a) * 8;
    }
    final corrected =
        await ledger?.corrected(_host, source.language, input) ?? input;
    return TranslateEstimate(
      input: corrected,
      output: output,
      parts: parts.length,
      done: done,
    );
  }

  /// Translates [source] into [to], resuming a run that was stopped, and
  /// returns the translation; saving it is the caller's, so it is synced
  /// as any transcript is. Throws [AiFailure] when it cannot.
  Future<Transcript> translate({
    required AiClipRef clip,
    required String title,
    required Transcript source,
    required String to,
    List<String> terms = const [],
    AiCancel? cancel,
    TranslateProgress? onProgress,
  }) async {
    final target = Transcript.baseLanguage(to);
    if (target == source.language) {
      throw ArgumentError.value(to, 'to', 'the transcript is in it already');
    }
    final lines = [for (final s in source.segments) s.text];
    if (lines.isEmpty) {
      throw AiFailure(AiFailureKind.malformed, message: 'No text to send.');
    }
    // Said before the first part, not found at the connection: a private
    // clip is never sent outside the home, and nothing is half begun.
    if (!provider.endpoint.local && await provider.keepsHome(clip)) {
      throw AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.privateClip,
      );
    }
    final done = [...?await _kept(source, target)];
    onProgress?.call(done.length, lines.length);
    final ask = _Ask(this, clip, title, source.language, target, terms, cancel);
    for (final (a, b) in partsOf(lines, start: done.length)) {
      done.addAll(await ask.part(lines, a, b, done));
      if (done.length < lines.length) {
        await store?.writePart(_built(source, target, done));
      }
      onProgress?.call(done.length, lines.length);
    }
    await store?.removePart(source.canonicalUrl, target);
    return _built(source, target, done);
  }

  /// The lines a stopped run translated, when they still match [source]
  /// line for line; null when there are none or the text changed since.
  Future<List<String>?> _kept(Transcript source, String to) async {
    final part = await store?.readPart(source.canonicalUrl, to);
    if (part == null || part.from != source.language) return null;
    final segments = source.segments;
    if (part.segments.length >= segments.length) return null;
    for (final (i, s) in part.segments.indexed) {
      if (s.start != segments[i].start) return null;
    }
    return [for (final s in part.segments) s.text];
  }

  Transcript _built(Transcript source, String to, List<String> lines) =>
      Transcript(
        canonicalUrl: source.canonicalUrl,
        language: to,
        source: Transcript.translation,
        fetchedAt: _clock(),
        segments: [
          for (final (i, text) in lines.indexed)
            TranscriptSegment(
              start: source.segments[i].start,
              end: source.segments[i].end,
              text: text,
            ),
        ],
        reader: SubtitleParser.version,
        model: model,
        from: source.language,
      );
}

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
