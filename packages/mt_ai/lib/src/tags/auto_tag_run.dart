/// What tagging a library is expected to take, for the dialog that asks
/// before it starts.
final class AutoTagEstimate {
  const AutoTagEstimate({
    required this.clips,
    required this.requests,
    required this.input,
    required this.output,
  });

  /// Clips not yet tagged.
  final int clips;
  final int requests;
  final int input;
  final int output;

  int get tokens => input + output;
}

/// How a run ended, for the line under the progress bar.
final class AutoTagRun {
  const AutoTagRun({
    this.tagged = 0,
    this.none = 0,
    this.unanswered = 0,
    this.private = 0,
  });

  /// Clips given at least one tag.
  final int tagged;

  /// Clips read with nothing sure enough to put on.
  final int none;

  /// Clips the model did not answer: they are asked again next time.
  final int unanswered;

  /// Private clips left out, the provider being outside the home.
  final int private;
}
