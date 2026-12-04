import '../provider/ai_endpoint.dart';

/// The jobs a model is chosen for, each with its own model: a summary
/// wants the better model, tags and translations are many and light.
enum AiTask {
  summary,
  tags,
  translation,
  questions;

  /// The jobs the setup asks a model for. Questions are not among them:
  /// one less choice for a first setup, and until a model is chosen on
  /// their own page they use the summary's.
  static const chosenAtSetup = [summary, tags, translation];
}

/// What a provider says it does with what it is sent, as read from its own
/// pages when its template was added. The apps show the matching sentence in
/// the disclosure before the first send.
enum AiPolicy {
  /// Not used for training; kept 30 days.
  noTraining30Days,

  /// Not used for training; kept up to 30 days to check for abuse.
  noTrainingAbuseCheck,

  /// A free key: what is sent trains the models, and people read it.
  freeKeyTrains,

  /// Depends on the provider a request is routed to.
  dependsOnRoute,

  /// Not checked by us; the user is pointed to the provider's own page.
  unchecked,

  /// Nothing leaves the user's own network.
  local,
}

/// A provider the settings offer ready-made: its address and request
/// shape are fixed, so the user only pastes a key. A fixed address is
/// never edited: a message or a file can never point a template elsewhere.
final class AiTemplate {
  const AiTemplate({
    required this.id,
    required this.name,
    required this.protocol,
    required this.address,
    required this.policy,
    this.local = false,
    this.structured = AiStructuredOutput.none,
    this.extraBody = const {},
    this.keysPage,
    this.keyPrefixes = const [],
    this.models = const {},
  });

  final String id;

  /// The provider's own name, never translated.
  final String name;
  final AiProtocol protocol;

  /// The address requests go to. For a local program, the usual address on
  /// this computer, which the user changes to where it runs.
  final String address;
  final AiPolicy policy;

  /// A program the user runs on their own machines: no key, no cost.
  final bool local;
  final AiStructuredOutput structured;
  final Map<String, Object?> extraBody;

  /// Where the user creates a key.
  final Uri? keysPage;

  /// How this provider's keys begin, to notice a key pasted into another
  /// provider's template. A hint, never a refusal. A provider may issue
  /// more than one shape at once while it changes its format.
  final List<String> keyPrefixes;

  /// Suggested models. The list itself is read from the provider; these
  /// are preselected when the provider offers them.
  final Map<AiTask, String> models;

  /// "Another address": any server that speaks the OpenAI shape.
  bool get custom => id == AiTemplates.otherId;

  bool get needsKey => !local && !custom;

  AiEndpoint endpoint({String? address, bool localOnly = false, bool? local}) =>
      AiEndpoint.parse(
        address ?? this.address,
        protocol: protocol,
        local: local ?? this.local,
        localOnly: localOnly,
        structured: structured,
        extraBody: extraBody,
      );

  /// True when [key] looks like another provider's key.
  bool looksForeign(String key) {
    if (keyPrefixes.isEmpty || key.isEmpty) return false;
    return !keyPrefixes.any(key.startsWith);
  }
}

/// The ready-made providers, in the order the wizard lists them: the
/// recommended one, the free one, then the rest. Only DeepSeek and Ollama were
/// tried for real (2026-11-20); the others follow their documentation and are
/// tried before any guide names them.
abstract final class AiTemplates {
  static const otherId = 'other';

  static final anthropic = AiTemplate(
    id: 'anthropic',
    name: 'Anthropic',
    protocol: AiProtocol.anthropic,
    address: 'https://api.anthropic.com',
    policy: AiPolicy.noTraining30Days,
    structured: AiStructuredOutput.schema,
    keysPage: Uri.parse('https://platform.claude.com/settings/keys'),
    keyPrefixes: const ['sk-ant-'],
    models: const {
      AiTask.summary: 'claude-opus-5-5',
      AiTask.tags: 'claude-haiku-5-5',
      AiTask.translation: 'claude-haiku-5-5',
      // Up to six steps a question, each sending its excerpts again: the
      // middle model reads what it is shown well enough, at less cost.
      AiTask.questions: 'claude-sonnet-5-5',
    },
  );

  static final openAi = AiTemplate(
    id: 'openai',
    name: 'OpenAI',
    protocol: AiProtocol.openAiCompatible,
    address: 'https://api.openai.com/v1',
    policy: AiPolicy.noTrainingAbuseCheck,
    structured: AiStructuredOutput.schema,
    keysPage: Uri.parse('https://platform.openai.com/api-keys'),
    keyPrefixes: const ['sk-'],
  );

  /// Measured: its fast model thinks before every answer unless told not
  /// to, at four to five times the tokens, and it refuses a JSON schema
  /// but accepts "some JSON object".
  static final deepSeek = AiTemplate(
    id: 'deepseek',
    name: 'DeepSeek',
    protocol: AiProtocol.openAiCompatible,
    address: 'https://api.deepseek.com',
    policy: AiPolicy.unchecked,
    structured: AiStructuredOutput.jsonObject,
    extraBody: const {
      'thinking': {'type': 'disabled'},
    },
    keysPage: Uri.parse('https://platform.deepseek.com/api_keys'),
    keyPrefixes: const ['sk-'],
    models: const {
      AiTask.summary: 'deepseek-flash',
      AiTask.tags: 'deepseek-flash',
      AiTask.translation: 'deepseek-flash',
      AiTask.questions: 'deepseek-flash',
    },
  );

  static final gemini = AiTemplate(
    id: 'gemini',
    name: 'Gemini',
    protocol: AiProtocol.openAiCompatible,
    address: 'https://generativelanguage.googleapis.com/v1beta/openai',
    policy: AiPolicy.freeKeyTrains,
    structured: AiStructuredOutput.schema,
    keysPage: Uri.parse('https://aistudio.google.com/apikey'),
    // AI Studio's new keys begin with AQ. and the older ones with AIza;
    // both are still served.
    keyPrefixes: const ['AQ.', 'AIza'],
  );

  static final openRouter = AiTemplate(
    id: 'openrouter',
    name: 'OpenRouter',
    protocol: AiProtocol.openAiCompatible,
    address: 'https://openrouter.ai/api/v1',
    policy: AiPolicy.dependsOnRoute,
    structured: AiStructuredOutput.jsonObject,
    // Providers that keep what they are sent are not routed to.
    extraBody: const {
      'provider': {'data_collection': 'deny'},
    },
    keysPage: Uri.parse('https://openrouter.ai/settings/keys'),
    keyPrefixes: const ['sk-or-'],
  );

  static final groq = AiTemplate(
    id: 'groq',
    name: 'Groq',
    protocol: AiProtocol.openAiCompatible,
    address: 'https://api.groq.com/openai/v1',
    policy: AiPolicy.unchecked,
    structured: AiStructuredOutput.jsonObject,
    keysPage: Uri.parse('https://console.groq.com/keys'),
    keyPrefixes: const ['gsk_'],
  );

  static const ollama = AiTemplate(
    id: 'ollama',
    name: 'Ollama',
    protocol: AiProtocol.openAiCompatible,
    address: 'http://localhost:11434',
    policy: AiPolicy.local,
    local: true,
    structured: AiStructuredOutput.jsonObject,
  );

  static const lmStudio = AiTemplate(
    id: 'lmstudio',
    name: 'LM Studio',
    protocol: AiProtocol.openAiCompatible,
    address: 'http://localhost:1234',
    policy: AiPolicy.local,
    local: true,
    structured: AiStructuredOutput.schema,
  );

  static const other = AiTemplate(
    id: otherId,
    name: '',
    protocol: AiProtocol.openAiCompatible,
    address: '',
    policy: AiPolicy.unchecked,
  );

  /// The one a newcomer is pointed to: the one tried longest here, cheap,
  /// and it answers when asked. The free one after it is often busy.
  static AiTemplate get recommended => deepSeek;

  static final List<AiTemplate> cloud = [
    deepSeek,
    gemini,
    openAi,
    anthropic,
    openRouter,
    groq,
  ];

  static final List<AiTemplate> onNetwork = [ollama, lmStudio];

  static List<AiTemplate> get all => [...cloud, ...onNetwork, other];

  static AiTemplate? byId(String id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }
}
