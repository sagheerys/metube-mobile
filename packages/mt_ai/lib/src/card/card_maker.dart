import 'dart:convert';

import 'package:mt_transcripts/mt_transcripts.dart';

import '../provider/ai_failure.dart';
import '../provider/ai_http.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_reply.dart';
import '../store/ai_bad_replies.dart';
import '../store/ai_ledger.dart';
import '../store/artifact_store.dart';
import '../text/text_pack.dart';
import 'card_check.dart';
import 'card_join.dart';
import 'card_prompt.dart';
import 'clip_card.dart';

/// Told before each request: the first part is 1. A card made in one
/// request has one part; one made in parts has a last request that joins
/// them.
typedef CardProgress = void Function(int step, int steps);

/// What a card is expected to take, said before it is asked for.
final class CardEstimate {
  const CardEstimate({
    required this.input,
    required this.output,
    required this.parts,
  });

  final int input;

  /// About what the answer takes, not its upper limit.
  final int output;

  /// The text's parts: more than one for a model with a short context.
  final int parts;

  int get tokens => input + output;
}

/// The widest a provider on the internet is sent in one request. Wider
/// than any clip's text in practice; it is there so a five-hour stream
/// does not fail on a model with a smaller window than its name suggests.
const _wideContext = 100000;

/// Room left for the clip's header and the user's own wishes.
const _headroom = 400;

/// Makes a clip's card: packs its text, asks the model (in parts when the
/// text does not fit the model's context), checks the answer, counts the
/// tokens, and saves the card.
final class CardMaker {
  CardMaker({
    required this.provider,
    required this.model,
    this.ledger,
    this.store,
    this.contextTokens,
    this.badReplies,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AiProvider provider;
  final String model;
  final AiLedger? ledger;
  final ArtifactStore? store;

  /// Where an answer that could not be read is kept to be looked into.
  final AiBadReplies? badReplies;

  /// The context the model runs with, for a local program; null for a
  /// provider on the internet.
  final int? contextTokens;
  final DateTime Function() _clock;

  String get _host => provider.endpoint.host;

  /// [pack] in the parts it is sent in.
  List<TextChunk> chunksOf(
    TextPack pack,
    CardWishes wishes, {
    List<Duration> chapterStarts = const [],
  }) {
    final rules = estimateTokens(
      cardInstructions(language: 'English', length: wishes.length, part: true),
    );
    final context = contextTokens ?? _wideContext;
    final room = context - rules - wishes.length.outputTokens - _headroom;
    return pack.chunks(room < 500 ? 500 : room, chapterStarts: chapterStarts);
  }

  /// What a card of [transcript] is expected to take, corrected by what
  /// the provider counted for this language before.
  Future<CardEstimate> estimate(
    Transcript transcript, {
    required String language,
    CardWishes wishes = const CardWishes(),
    List<Duration> chapterStarts = const [],
  }) async {
    final pack = TextPack.of(transcript.segments);
    final chunks = chunksOf(pack, wishes, chapterStarts: chapterStarts);
    final rules = estimateTokens(
      cardInstructions(
        language: languageName(language),
        length: wishes.length,
        part: chunks.length > 1,
      ),
    );
    var input = pack.tokens + chunks.length * (rules + 80);
    var output = wishes.length.outputTokens * chunks.length ~/ 2;
    if (chunks.length > 1) {
      input += 200 + output;
      output += 300;
    }
    final corrected =
        await ledger?.corrected(_host, transcript.language, input) ?? input;
    return CardEstimate(input: corrected, output: output, parts: chunks.length);
  }

  /// Asks for the card of [clip] from [transcript], written in
  /// [language], and saves it when there is a store. Throws [AiFailure]
  /// when it cannot, and [ArtifactEditedError] over a card the user edited
  /// unless [replaceEdited].
  Future<ClipCard> make({
    required CardClip clip,
    required Transcript transcript,
    required String language,
    CardWishes wishes = const CardWishes(),
    List<Duration> chapterStarts = const [],
    AiCancel? cancel,
    CardProgress? onProgress,
    bool replaceEdited = false,
  }) async {
    final pack = TextPack.of(transcript.segments);
    if (pack.isEmpty) {
      throw AiFailure(AiFailureKind.malformed, message: 'No text to send.');
    }
    final chunks = chunksOf(pack, wishes, chapterStarts: chapterStarts);
    final steps = chunks.length == 1 ? 1 : chunks.length + 1;
    final basis = CardBasis(
      source: transcript.source,
      language: transcript.language,
      parts: chunks.length,
      length: wishes.length,
      extra: wishes.extraSent,
    );
    final name = languageName(language);
    final raws = <String>[];
    var answeredBy = model;

    final parts = <ClipCard>[];
    for (var i = 0; i < chunks.length; i++) {
      onProgress?.call(i + 1, steps);
      final system = cardInstructions(
        language: name,
        length: wishes.length,
        points: pointsPerPart(wishes.length, chunks.length),
        chapters: chaptersPerPart(chunks.length),
        part: chunks.length > 1,
      );
      final user = cardContent(clip, chunks[i], wishes, language: name);
      final (reply, part) = await _ask(
        AiRequest(
          model: model,
          system: system,
          user: user,
          maxOutputTokens: wishes.length.outputTokens,
          schema: cardSchema,
          schemaName: 'card',
          estimatedInputTokens: estimateTokens(system) + estimateTokens(user),
          clip: clip.ref,
          task: 'summary',
        ),
        clip,
        transcript.language,
        cancel,
        (text) => readCard(
          text,
          paragraphs: chunks[i].paragraphs,
          sent: user,
          duration: clip.duration,
          basis: basis,
          language: language,
        ),
      );
      raws.add(reply.raw);
      answeredBy = reply.model;
      parts.add(part);
    }

    var card = parts.first;
    if (parts.length > 1) {
      onProgress?.call(steps, steps);
      final system = joinInstructions(language: name, length: wishes.length);
      final user = joinContent(clip, parts, chunks, language: name);
      final (reply, joined) = await _ask(
        AiRequest(
          model: model,
          system: system,
          user: user,
          maxOutputTokens: 900,
          schema: joinSchema,
          schemaName: 'card_join',
          estimatedInputTokens: estimateTokens(system) + estimateTokens(user),
          clip: clip.ref,
          task: 'summary',
        ),
        clip,
        transcript.language,
        cancel,
        (text) => joinCards(
          text,
          parts,
          length: wishes.length,
          basis: basis,
          language: language,
        ),
      );
      raws.add(reply.raw);
      answeredBy = reply.model;
      card = joined;
    }

    // Cancelled while the last answer was on its way, as when the clip is
    // deleted: no card is kept for a clip that is gone.
    if (cancel?.isCancelled ?? false) {
      throw AiFailure(AiFailureKind.cancelled);
    }
    await store?.write(
      Artifact(
        id: ArtifactId(ClipCard.kind, clip.canonicalUrl, language),
        model: answeredBy,
        createdAt: _clock(),
        data: card.toJson(),
        textPrint: printOfText(pack.whole.text),
        promptVersion: cardPromptVersion,
      ),
      raw: raws.length == 1 ? raws.single : jsonEncode(raws),
      replaceEdited: replaceEdited,
    );
    return card;
  }

  /// Sends one request, reads its answer with [read], and counts it: a
  /// failed request too once it left, since it may still be billed, and an
  /// answer that could not be read as such.
  Future<(AiReply, T)> _ask<T>(
    AiRequest request,
    CardClip clip,
    String textLanguage,
    AiCancel? cancel,
    T Function(String text) read,
  ) async {
    if (cancel?.isCancelled ?? false) {
      throw AiFailure(AiFailureKind.cancelled);
    }
    Future<void> count(String model, AiUsage usage, String outcome) async =>
        ledger?.record(
          task: 'summary',
          host: _host,
          model: model,
          usage: usage,
          outcome: outcome,
          clip: clip.canonicalUrl,
          language: textLanguage,
          estimated: outcome == 'ok' ? request.estimatedInputTokens : null,
        );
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
      return (reply, value);
    } on AiFailure catch (f) {
      await count(reply.model, reply.usage, f.kind.name);
      final kept = badReplies;
      if (f.kind != AiFailureKind.malformed || kept == null) rethrow;
      throw f.withKeptReply(
        await kept.keep(
          task: 'summary',
          model: reply.model,
          why: f.details,
          raw: reply.raw,
        ),
      );
    }
  }
}
