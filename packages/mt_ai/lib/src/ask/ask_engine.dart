import '../provider/ai_failure.dart';
import '../provider/ai_http.dart' show AiCancel;
import '../provider/ai_output.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_reply.dart';
import '../store/ai_ledger.dart';
import '../text/text_pack.dart' show estimateTokens;
import 'ask_models.dart';
import 'ask_prompt.dart';

/// Answers a question from one clip or from the library, a step at a time:
/// at each step the model asks for a search or a stretch to read, the
/// [source] finds it on the device, and the model sees what was found. The
/// model never reaches the clips itself; it only sees the excerpts, and an
/// answer may cite only those.
final class AskEngine {
  AskEngine({
    required this.provider,
    required this.model,
    required this.source,
    this.limits = const AskLimits(),
    this.ledger,
    this.language = 'English',
    this.languages = const [],
  });

  final AiProvider provider;
  final String model;
  final AskSource source;
  final AskLimits limits;
  final AiLedger? ledger;

  /// The language the answer is written in, by name.
  final String language;

  /// The languages the clips speak, by name, most first: the model is
  /// told, so it searches an English clip with English words.
  final List<String> languages;

  static const _outputTokens = 1200;
  static const _maxExcerpts = 40;
  static const _maxSentences = 12;

  /// A clip whose whole text fits in this many characters is shown whole
  /// from the start: a reel's runs to a few thousand.
  static const _wholeClipChars = 9000;
  static const _wholeClipSec = 24 * 3600;

  /// Answers [question]. With [clip], about that clip alone. [onStep]
  /// hears each step as it starts, numbered from 1.
  Future<AskAnswer> ask(
    String question, {
    String? clip,
    String? clipTitle,
    List<AskTurn> earlier = const [],
    void Function(AskStep step, int number)? onStep,
    AskTrail? from,
    AiCancel? cancel,
  }) async {
    final excerpts = <AskExcerpt>[];
    final names = <String, String>{?clip: 'C1'};
    final done = <String>[];
    final queries = <String>[];
    var input = 0, output = 0, steps = 0;
    var answeredBy = model;

    void keep(List<AskExcerpt> found) {
      for (final e in found) {
        if (excerpts.length >= _maxExcerpts) return;
        final twice = excerpts.any(
          (x) => x.clip == e.clip && x.atSec == e.atSec && x.screen == e.screen,
        );
        if (twice) continue;
        names.putIfAbsent(e.clip, () => 'C${names.length + 1}');
        excerpts.add(e);
      }
    }

    if (from != null) {
      keep(from.excerpts);
      done.addAll(from.done);
      queries.addAll(from.queries);
    }

    // The first look is free: a short clip is read whole, which answers
    // most questions about a reel in one request; the library is searched
    // for the question as written, before the model asks for anything.
    if (from != null) {
      // Going on: what was found is already in hand.
    } else if (clip != null) {
      final whole = await source.read(clip, 0, _wholeClipSec);
      if (whole.fold(0, (n, e) => n + e.text.length) <= _wholeClipChars) {
        keep(whole);
        done.add('read the whole clip');
      }
    } else {
      steps++;
      onStep?.call(AskStep.search(question), steps);
      keep(await source.search(question));
      done.add('searched the question as written');
    }

    while (true) {
      if (cancel?.isCancelled ?? false) {
        throw AiFailure(AiFailureKind.cancelled);
      }
      final system = askInstructions(oneClip: clip != null, language: language);
      String content(bool mustAnswer) => askContent(
        question: question,
        earlier: earlier,
        excerpts: excerpts,
        clipNames: names,
        done: done,
        stepsLeft: limits.steps - steps,
        mustAnswer: mustAnswer,
        oneClipTitle: clipTitle,
        languages: languages,
        notSearchedIn: _notSearchedIn(queries),
      );
      var mustAnswer = steps >= limits.steps;
      var user = content(mustAnswer);
      var estimate = estimateTokens(system) + estimateTokens(user);
      // Room for one more step and then the answer; failing that, the
      // answer now.
      if (!mustAnswer &&
          input + output + 2 * (estimate + _outputTokens) > limits.tokens) {
        mustAnswer = true;
        user = content(true);
        estimate = estimateTokens(system) + estimateTokens(user);
      }
      final request = AiRequest(
        model: model,
        system: system,
        user: user,
        maxOutputTokens: _outputTokens,
        schema: askSchema(answerOnly: mustAnswer),
        schemaName: 'ask_step',
        estimatedInputTokens: estimate,
        clip: clip == null ? null : source.refOf(clip),
        clips: [
          for (final c in names.keys)
            if (c != clip) source.refOf(c),
        ],
        task: 'questions',
      );
      final reply = await _send(request, cancel);
      input += reply.usage.input;
      output += reply.usage.output;
      answeredBy = reply.model;
      final json = readJsonObject(reply.text);
      if (json == null) {
        throw AiFailure(
          AiFailureKind.malformed,
          message: 'The step was not one JSON object.',
          model: reply.model,
          sent: true,
        );
      }
      // A provider that takes JSON without holding it to the shape can
      // leave the action out: an answer, or a phrase to search, still says
      // which it is.
      final action =
          json['action'] ??
          (json['answer'] != null
              ? 'answer'
              : json['query'] != null
              ? 'search'
              : null);
      if (mustAnswer || action == 'answer') {
        // Told to answer, the search was cut short: by the steps when they
        // ran out, otherwise by the tokens.
        final stop = !mustAnswer
            ? AskStop.none
            : steps >= limits.steps
            ? AskStop.steps
            : AskStop.tokens;
        // One answer in a single string, its evidence beside it, as a
        // provider without the shape may write it.
        final said = json['answer'];
        return _answer(
          said is String
              ? [
                  {'text': said, 'evidence': json['evidence'] ?? const []},
                ]
              : said,
          excerpts,
          steps: steps,
          usage: AiUsage(input: input, output: output),
          model: answeredBy,
          stop: stop,
          trail: AskTrail(
            excerpts: List.of(excerpts),
            done: List.of(done),
            queries: List.of(queries),
          ),
        );
      }
      steps++;
      if (action == 'read') {
        final named = '${json['clip']}';
        final target = names.entries
            .where((e) => e.value == named)
            .firstOrNull
            ?.key;
        final from = json['from_sec'], to = json['to_sec'];
        if (target != null && from is int && to is int) {
          final start = from < 0 ? 0 : from;
          final end = to < start
              ? start
              : (to - start > 120 ? start + 120 : to);
          final title = target == clip
              ? clipTitle ?? ''
              : excerpts.firstWhere((e) => e.clip == target).title;
          onStep?.call(AskStep.read(title, start), steps);
          keep(await source.read(target, start, end));
          done.add('read $named $start–$end s');
          continue;
        }
        done.add('a read with no clip seen, skipped');
        continue;
      }
      final query = '${json['query'] ?? ''}'.trim();
      if (query.isEmpty) {
        done.add('an empty search, skipped');
        continue;
      }
      queries.add(query);
      onStep?.call(AskStep.search(query), steps);
      final before = excerpts.length;
      keep(await source.search(query));
      done.add('searched "$query": ${excerpts.length - before} new');
    }
  }

  /// The library's languages no search was written in yet, told apart
  /// by their script: a model asked in Arabic tends to search in Arabic,
  /// and an English clip is never found that way.
  List<String> _notSearchedIn(List<String> queries) {
    if (queries.isEmpty) return const [];
    final arabic = queries.any(_arabic.hasMatch);
    final other = queries.any((q) => !_arabic.hasMatch(q));
    return [
      for (final l in languages)
        if (l == 'Arabic' ? !arabic : l == 'English' && !other) l,
    ];
  }

  static final _arabic = RegExp('[\u0600-\u06FF]');

  /// The answer as checked: a citation of an excerpt the model was never
  /// shown is dropped, and the sentence with no citation left reads as
  /// the model's own knowledge.
  AskAnswer _answer(
    Object? raw,
    List<AskExcerpt> excerpts, {
    required int steps,
    required AiUsage usage,
    required String model,
    required AskStop stop,
    AskTrail? trail,
  }) {
    final numbers = <int, int>{};
    final citations = <AskCitation>[];
    final sentences = <AskSentence>[];
    for (final item in raw is List ? raw.take(_maxSentences) : const []) {
      if (item is! Map) continue;
      final text = cleanModelText('${item['text'] ?? ''}');
      if (text.isEmpty) continue;
      final cited = <int>[];
      for (final n
          in item['evidence'] is List ? item['evidence'] as List : []) {
        if (n is! int || n < 1 || n > excerpts.length) continue;
        final number = numbers.putIfAbsent(n, () {
          final e = excerpts[n - 1];
          citations.add(
            AskCitation(
              number: citations.length + 1,
              clip: e.clip,
              title: e.title,
              atSec: e.atSec,
              quote: e.text,
            ),
          );
          return citations.length;
        });
        if (!cited.contains(number)) cited.add(number);
      }
      sentences.add(
        AskSentence(text.length > 600 ? text.substring(0, 600) : text, cited),
      );
    }
    return AskAnswer(
      sentences: sentences,
      citations: citations,
      steps: steps,
      usage: usage,
      model: model,
      stop: stop,
      trail: trail,
    );
  }

  Future<AiReply> _send(AiRequest request, AiCancel? cancel) async {
    final host = provider.endpoint.host;
    try {
      final reply = await provider.complete(request, cancel: cancel);
      await ledger?.record(
        task: 'questions',
        host: host,
        model: reply.model,
        usage: reply.usage,
        clip: request.clip?.canonicalUrl,
        estimated: request.estimatedInputTokens,
      );
      return reply;
    } on AiFailure catch (f) {
      if (f.sent) {
        await ledger?.record(
          task: 'questions',
          host: host,
          model: f.model ?? request.model,
          usage: const AiUsage(),
          outcome: f.kind.name,
        );
      }
      rethrow;
    }
  }
}
