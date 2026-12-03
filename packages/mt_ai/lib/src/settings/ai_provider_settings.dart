import 'dart:convert';

import '../provider/ai_endpoint.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_secret.dart';
import '../provider/home_network.dart';
import 'ai_templates.dart';

/// What the last connection test found, kept to say on the page.
final class AiCheck {
  const AiCheck({
    required this.at,
    required this.passed,
    this.models = 0,
    this.structured = false,
    this.failure,
  });

  final DateTime at;
  final bool passed;

  /// How many chat models the provider offered.
  final int models;

  /// A small request with a required JSON answer came back as JSON.
  final bool structured;

  /// The failure kind's name, when it did not pass.
  final String? failure;

  Map<String, Object?> toJson() => {
    'at': at.toUtc().toIso8601String(),
    'passed': passed,
    'models': models,
    'structured': structured,
    'failure': ?failure,
  };

  static AiCheck? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final at = DateTime.tryParse('${raw['at']}');
    if (at == null) return null;
    return AiCheck(
      at: at,
      passed: raw['passed'] == true,
      models: raw['models'] is int ? raw['models'] as int : 0,
      structured: raw['structured'] == true,
      failure: raw['failure'] is String ? raw['failure'] as String : null,
    );
  }
}

/// The provider as the user set it up: which template, where it is, the
/// model for each task. Kept on this device only, like the key: the
/// address of a program on one home network means nothing on another.
final class AiProviderSettings {
  const AiProviderSettings({
    required this.templateId,
    required this.address,
    required this.addedAt,
    this.protocol = AiProtocol.openAiCompatible,
    this.localOnly = false,
    this.models = const {},
    this.contextTokens,
    this.check,
  });

  final String templateId;
  final String address;

  /// For "another address" only; a template fixes its own.
  final AiProtocol protocol;
  final DateTime addedAt;
  final bool localOnly;
  final Map<AiTask, String> models;

  /// The context the local program runs its model with. Ollama's own
  /// default is 4096 below 24 GB of graphics memory.
  final int? contextTokens;
  final AiCheck? check;

  static const localContextDefault = 4096;

  AiTemplate get template => AiTemplates.byId(templateId) ?? AiTemplates.other;

  /// A local program's template pointed at a home address. Its address is
  /// the user's to edit, and the same template aimed at a server on the
  /// internet is not local: the screen must not say the text stays home,
  /// and the monthly and daily limits must hold for it.
  bool get local => template.local && looksHome;

  /// What the provider does with the text. A local program's template
  /// aimed at an outside server answers for no one's policy.
  AiPolicy get policy =>
      template.local && !local ? AiPolicy.unchecked : template.policy;

  AiEndpoint get endpoint => _endpoint(local: local);

  AiEndpoint _endpoint({bool? local}) {
    final t = template;
    if (!t.custom) {
      return t.endpoint(address: address, localOnly: localOnly, local: local);
    }
    return AiEndpoint.parse(address, protocol: protocol, localOnly: localOnly);
  }

  /// Whether a request about a private clip would reach this provider,
  /// judged by its address alone: for a screen to say so before anything
  /// starts. The send itself checks the address it connects to.
  bool get looksHome {
    try {
      return looksLikeHomeName(_endpoint().host);
    } on AiAddressError {
      return false;
    }
  }

  /// The model for [task]; for questions with none, the summary's; else
  /// the one any task has.
  String? modelFor(AiTask task) =>
      models[task] ??
      (task == AiTask.questions ? models[AiTask.summary] : null) ??
      (models.isEmpty ? null : models.values.first);

  AiProviderSettings copyWith({
    bool? localOnly,
    Map<AiTask, String>? models,
    int? contextTokens,
    AiCheck? check,
  }) => AiProviderSettings(
    templateId: templateId,
    address: address,
    protocol: protocol,
    addedAt: addedAt,
    localOnly: localOnly ?? this.localOnly,
    models: models ?? this.models,
    contextTokens: contextTokens ?? this.contextTokens,
    check: check ?? this.check,
  );

  String encode() => jsonEncode({
    'template': templateId,
    'address': address,
    'protocol': protocol.name,
    'added': addedAt.toUtc().toIso8601String(),
    if (localOnly) 'localOnly': true,
    'models': {for (final e in models.entries) e.key.name: e.value},
    'context': ?contextTokens,
    'check': ?check?.toJson(),
  });

  /// Null for text that is not a saved provider, so damaged settings read
  /// as "no provider yet" instead of failing.
  static AiProviderSettings? decode(String? text) {
    if (text == null) return null;
    try {
      final raw = jsonDecode(text);
      if (raw is! Map) return null;
      final id = raw['template'], address = raw['address'];
      final added = DateTime.tryParse('${raw['added']}');
      if (id is! String || address is! String || added == null) return null;
      final models = raw['models'] is Map ? raw['models'] as Map : const {};
      return AiProviderSettings(
        templateId: id,
        address: address,
        protocol:
            AiProtocol.values.asNameMap()['${raw['protocol']}'] ??
            AiProtocol.openAiCompatible,
        addedAt: added,
        localOnly: raw['localOnly'] == true,
        models: {
          for (final t in AiTask.values)
            if (models[t.name] case final String m when m.isNotEmpty) t: m,
        },
        contextTokens: raw['context'] is int ? raw['context'] as int : null,
        check: AiCheck.fromJson(raw['check']),
      );
    } on FormatException {
      return null;
    }
  }
}

/// The key as the secret store holds it: the host it was pasted for, a
/// line break, then the key. Read back only for that same host, so a key
/// can never follow a changed address.
String encodeStoredKey(String host, AiSecret key) =>
    '${host.toLowerCase()}\n${key.reveal()}';

AiKey? decodeStoredKey(String? stored, String host) {
  if (stored == null) return null;
  final at = stored.indexOf('\n');
  if (at <= 0) return null;
  final savedFor = stored.substring(0, at);
  if (savedFor != host.toLowerCase()) return null;
  final key = AiSecret(stored.substring(at + 1));
  return key.isEmpty ? null : AiKey(savedFor, key);
}
