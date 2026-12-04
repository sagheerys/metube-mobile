/// Called before each request with its number and the total; the first is 1. A
/// card made in one request has one part; one made in parts has a last request
/// that joins them.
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
