import '../provider/ai_failure.dart';
import '../provider/ai_http.dart';
import '../provider/ai_output.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_reply.dart';

/// What the connection test checks, in order. It stops at the first that
/// fails, so the page can say which one and what fixes it.
enum AiCheckStep {
  /// The address answers as a provider.
  reach,

  /// The key is accepted (or none is needed).
  key,

  /// The models are listed, and there is at least one.
  models,

  /// A small request held to a JSON answer comes back as JSON: the shape
  /// every feature reads.
  structured,
}

typedef AiCheckLine = ({AiCheckStep step, bool ok});

/// The test's outcome: a line per step that ran, the models it found, and
/// the failure where it stopped.
final class AiConnectionReport {
  const AiConnectionReport(this.lines, {this.models = const [], this.failure});

  final List<AiCheckLine> lines;
  final List<AiModel> models;
  final AiFailure? failure;

  bool get passed => failure == null && lines.every((l) => l.ok);

  /// The step that failed, if one did.
  AiCheckStep? get stoppedAt {
    for (final l in lines) {
      if (!l.ok) return l.step;
    }
    return null;
  }
}

/// The question the structured step asks: tiny, and answered the same way
/// by every model.
const _probeSchema = {
  'type': 'object',
  'properties': {
    'ok': {'type': 'boolean'},
  },
  'required': ['ok'],
};

/// Tests [provider]: first the model list (which proves the address and
/// the key at no cost), then one small request with [model], or the first
/// model listed, whose answer must be JSON. About 40 tokens.
Future<AiConnectionReport> testConnection(
  AiProvider provider, {
  String? model,
  AiCancel? cancel,
}) async {
  final lines = <AiCheckLine>[];
  var models = const <AiModel>[];
  try {
    models = await provider.models(cancel: cancel);
    lines
      ..add((step: AiCheckStep.reach, ok: true))
      ..add((step: AiCheckStep.key, ok: true));
  } on AiFailure catch (f) {
    // Some providers that copy Anthropic's shape have no model list: the
    // test goes on with the model the user named.
    final noList = f.kind == AiFailureKind.notAProvider && f.status == 404;
    if (!noList || model == null) {
      return AiConnectionReport(_failedAt(f), failure: f);
    }
    lines.add((step: AiCheckStep.reach, ok: true));
  }
  if (models.isEmpty && model == null) {
    final f = AiFailure(
      provider.endpoint.local
          ? AiFailureKind.localModelMissing
          : AiFailureKind.modelUnavailable,
    );
    return AiConnectionReport([
      ...lines,
      (step: AiCheckStep.models, ok: false),
    ], failure: f);
  }
  lines.add((step: AiCheckStep.models, ok: true));
  final ask = model ?? models.first.id;
  try {
    final reply = await provider.complete(
      AiRequest(
        model: ask,
        system: 'Answer with JSON only: {"ok": true}',
        user: 'Is this working?',
        maxOutputTokens: 256,
        schema: _probeSchema,
        schemaName: 'probe',
      ),
      cancel: cancel,
    );
    // Any JSON object passes: a small model may name the field its own
    // way, and what every feature needs is an object it can read.
    if (readJsonObject(reply.text) == null) {
      final f = AiFailure(AiFailureKind.malformed, model: reply.model);
      return AiConnectionReport(
        [...lines, (step: AiCheckStep.structured, ok: false)],
        models: models,
        failure: f,
      );
    }
  } on AiFailure catch (f) {
    return AiConnectionReport(
      [...lines, (step: AiCheckStep.structured, ok: false)],
      models: models,
      failure: f,
    );
  }
  return AiConnectionReport([
    ...lines,
    (step: AiCheckStep.structured, ok: true),
  ], models: models);
}

/// The lines for a failure of the model list: the address, or the key.
List<AiCheckLine> _failedAt(AiFailure f) => switch (f.kind) {
  AiFailureKind.keyRejected ||
  AiFailureKind.outOfCredit ||
  AiFailureKind.dailyQuota => [
    (step: AiCheckStep.reach, ok: true),
    (step: AiCheckStep.key, ok: false),
  ],
  _ => [(step: AiCheckStep.reach, ok: false)],
};
