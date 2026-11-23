/// One question to a model: fixed instructions, the content, and how long
/// the answer may be.
final class AiRequest {
  const AiRequest({
    required this.model,
    required this.user,
    this.system,
    this.maxOutputTokens = 1024,
    this.schema,
    this.schemaName = 'answer',
    this.estimatedInputTokens,
    this.clip,
    this.clips = const [],
    this.homeOnly = false,
    this.localOnly = false,
    this.task,
  });

  final String model;
  final String? system;
  final String user;
  final int maxOutputTokens;

  /// The JSON schema the answer must match, where the provider can hold it
  /// to one; otherwise the prompt asks for the shape and it is read
  /// leniently.
  final Map<String, Object?>? schema;
  final String schemaName;

  /// What the sender estimated the input at. A local program that reads
  /// far less than this cut the text to its context without saying so.
  final int? estimatedInputTokens;

  /// The clip the content comes from, when it comes from one: checked
  /// against the private list at the moment of sending.
  final AiClipRef? clip;

  /// The clips, when the content comes from several (a batch to tag):
  /// each checked against the private list like [clip].
  final List<AiClipRef> clips;

  /// Sent only to an address inside the home, judged by the address the
  /// name resolves to. Set by the provider for a private clip, never by
  /// the caller.
  final bool homeOnly;

  /// Held inside the home because "local only" was on at the moment of
  /// sending, not when the provider was set up: a job already running
  /// stops at its next request.
  final bool localOnly;

  /// What the request is for (`summary`), for the diagnostic log line.
  final String? task;

  /// This request, to be sent inside the home only.
  AiRequest staysHome({bool localOnly = false}) => AiRequest(
    model: model,
    user: user,
    system: system,
    maxOutputTokens: maxOutputTokens,
    schema: schema,
    schemaName: schemaName,
    estimatedInputTokens: estimatedInputTokens,
    clip: clip,
    clips: clips,
    homeOnly: true,
    localOnly: localOnly || this.localOnly,
    task: task,
  );
}

/// Which clip a request is about: enough to tell whether it is private.
final class AiClipRef {
  const AiClipRef({
    required this.canonicalUrl,
    this.folder,
    this.tags = const [],
  });

  final String canonicalUrl;

  /// The clip's top-level folder on the server.
  final String? folder;
  final List<String> tags;
}

/// Tokens, as the provider counted them. The truth the ledger keeps; an
/// amount of money is only an estimate made from these.
final class AiUsage {
  const AiUsage({
    this.input = 0,
    this.output = 0,
    this.cachedInput = 0,
    this.thinking = 0,
  });

  /// Every input token, the cached ones included.
  final int input;

  /// Every output token, the thinking ones included.
  final int output;
  final int cachedInput;
  final int thinking;

  Map<String, int> toJson() => {
    'input': input,
    'output': output,
    if (cachedInput > 0) 'cachedInput': cachedInput,
    if (thinking > 0) 'thinking': thinking,
  };
}

/// An answer that passed every check: it came from a provider, finished
/// cleanly, and has text in it.
final class AiReply {
  const AiReply({
    required this.text,
    required this.model,
    required this.usage,
    required this.raw,
    this.requestId,
  });

  /// The answer, cleaned of hidden characters and of any thinking.
  final String text;

  /// The model that answered, which may not be the one asked for: a
  /// router can send the request elsewhere, and that model is the one
  /// billed.
  final String model;
  final AiUsage usage;

  /// The reply body as received, kept beside what is made from it so a
  /// fix in reading it never has to pay for the answer again.
  final String raw;
  final String? requestId;
}

/// A model a provider offers.
final class AiModel {
  const AiModel(this.id, {this.contextTokens});

  final String id;

  /// The context window, when the provider says.
  final int? contextTokens;

  @override
  String toString() => id;
}
