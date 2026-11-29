import 'package:mt_core/mt_core.dart' show KeyValueStore, TypedReads;

import 'ask_models.dart';

/// The user's choices for questions, on this device.
final class AskSettings {
  const AskSettings({
    this.on = true,
    this.limits = const AskLimits(),
    this.keepConversations = false,
  });

  /// On unless turned off: nothing is sent without the user's question,
  /// and its cost shows under the field before it goes.
  final bool on;
  final AskLimits limits;

  /// Off by default: a conversation is gone when the clip or the search
  /// closes.
  final bool keepConversations;

  /// The step limits offered: a step is one search or one excerpt read.
  static const stepChoices = [3, 6, 10];

  /// The token limits offered, input and output together, per question.
  static const tokenChoices = [10000, 20000, 40000];

  AskSettings copyWith({bool? on, AskLimits? limits, bool? keep}) =>
      AskSettings(
        on: on ?? this.on,
        limits: limits ?? this.limits,
        keepConversations: keep ?? keepConversations,
      );
}

/// [AskSettings] in an app's key-value store, under its own [prefix].
final class AskSettingsStore {
  AskSettingsStore(this.store, {this.prefix = ''});

  final KeyValueStore store;
  final String prefix;

  String get _on => '${prefix}ask_on';
  String get _steps => '${prefix}ask_steps';
  String get _tokens => '${prefix}ask_tokens';
  String get _keep => '${prefix}ask_keep';

  /// What is saved, a value from another version or out of range read as
  /// the default.
  Future<AskSettings> read() async {
    const d = AskSettings();
    final steps = await store.getInt(_steps);
    final tokens = await store.getInt(_tokens);
    return AskSettings(
      on: await store.getBool(_on) ?? d.on,
      limits: AskLimits(
        steps: AskSettings.stepChoices.contains(steps)
            ? steps!
            : d.limits.steps,
        tokens: AskSettings.tokenChoices.contains(tokens)
            ? tokens!
            : d.limits.tokens,
      ),
      keepConversations: await store.getBool(_keep) ?? d.keepConversations,
    );
  }

  Future<void> write(AskSettings s) async {
    await store.setBool(_on, s.on);
    await store.setInt(_steps, s.limits.steps);
    await store.setInt(_tokens, s.limits.tokens);
    await store.setBool(_keep, s.keepConversations);
  }
}
