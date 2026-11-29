import '../provider/ai_reply.dart';

/// One piece of a clip's text the engine found and showed the model: what
/// an answer may cite. [atSec] is where it starts in the clip.
final class AskExcerpt {
  const AskExcerpt({
    required this.clip,
    required this.title,
    required this.atSec,
    required this.text,
    this.screen = false,
  });

  /// The clip's canonical URL.
  final String clip;
  final String title;
  final int atSec;
  final String text;

  /// Read off the clip's screen rather than heard.
  final bool screen;
}

/// Where the engine finds text. Each app gives its own, over its own
/// transcripts and search index; both run on the device and send nothing.
/// A clip the user set aside as private is the source's to leave out when
/// the answer goes to a provider on the internet.
abstract interface class AskSource {
  /// Pieces of text that match [query], best first, at most [limit].
  Future<List<AskExcerpt>> search(String query, {int limit = 6});

  /// What was said in [clip] from [fromSec] to [toSec], in a few pieces.
  Future<List<AskExcerpt>> read(String clip, int fromSec, int toSec);

  /// The clip's folder and tags, for the private list at sending time.
  AiClipRef refOf(String clip);
}

/// What the engine did at one step, for the line under the question.
enum AskStepKind { search, read }

final class AskStep {
  const AskStep.search(this.query)
    : kind = AskStepKind.search,
      clipTitle = null,
      atSec = null;

  const AskStep.read(String this.clipTitle, int this.atSec)
    : kind = AskStepKind.read,
      query = null;

  final AskStepKind kind;
  final String? query;
  final String? clipTitle;
  final int? atSec;
}

/// One excerpt an answer cites, numbered in the order first cited.
final class AskCitation {
  const AskCitation({
    required this.number,
    required this.clip,
    required this.title,
    required this.atSec,
    required this.quote,
  });

  final int number;
  final String clip;
  final String title;
  final int atSec;
  final String quote;
}

/// One sentence of an answer and the citations behind it. A sentence with
/// none is the model's own knowledge, and is shown as such.
final class AskSentence {
  const AskSentence(this.text, this.citations);

  final String text;
  final List<int> citations;

  bool get fromModel => citations.isEmpty;
}

/// Why the search stopped before the model chose to answer.
enum AskStop { none, steps, tokens }

/// How far one question may go, as the user set it.
final class AskLimits {
  const AskLimits({this.steps = 6, this.tokens = 20000});

  /// A step is one search or one excerpt read.
  final int steps;

  /// Input and output together, for the whole question.
  final int tokens;
}

/// The answer to one question.
final class AskAnswer {
  const AskAnswer({
    required this.sentences,
    required this.citations,
    required this.steps,
    required this.usage,
    required this.model,
    this.stop = AskStop.none,
    this.trail,
  });

  final List<AskSentence> sentences;
  final List<AskCitation> citations;
  final int steps;
  final AiUsage usage;
  final String model;
  final AskStop stop;

  /// What the search found and did, to go on from it with "search on".
  final AskTrail? trail;

  int get tokens => usage.input + usage.output;

  /// Nothing in the clips spoke to the question: no sentence cites any.
  bool get nothingFound => citations.isEmpty;

  /// The answer as plain text, for "copy".
  String get text => sentences.map((s) => s.text).join(' ');
}

/// An earlier question and its answer in the same conversation.
final class AskTurn {
  const AskTurn(this.question, this.answer);

  final String question;
  final String answer;
}

/// How far a question's search got: what it found and what it did. A
/// question stopped at a limit goes on from here with a fresh budget, and
/// nothing found is looked for again.
final class AskTrail {
  const AskTrail({
    required this.excerpts,
    required this.done,
    required this.queries,
  });

  final List<AskExcerpt> excerpts;
  final List<String> done;
  final List<String> queries;
}
