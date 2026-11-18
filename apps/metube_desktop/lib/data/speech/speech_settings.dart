import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import 'speech_catalog.dart';

/// When clips are transcribed.
enum SpeechWhen {
  /// Only the clip the user asks for. The default.
  asked,

  /// Also every new clip that arrives with no transcript in its language.
  newClips,
}

/// What the user set on the "Transcription" page. Off by default: turning
/// it on is what fetches a model, so nothing is downloaded unasked.
class SpeechSettings {
  const SpeechSettings({
    this.on = false,
    this.model = SpeechModel.accurate,
    this.when = SpeechWhen.asked,
    this.paces = const {},
  });

  final bool on;
  final SpeechModel model;
  final SpeechWhen when;

  /// Each model's measured pace on this computer, by model name.
  final Map<String, SpeechPace> paces;

  SpeechPace paceOf(SpeechModel m) => paces[m.name] ?? SpeechPace();

  SpeechSettings copyWith({
    bool? on,
    SpeechModel? model,
    SpeechWhen? when,
    Map<String, SpeechPace>? paces,
  }) => SpeechSettings(
    on: on ?? this.on,
    model: model ?? this.model,
    when: when ?? this.when,
    paces: paces ?? this.paces,
  );

  static const onKey = 'ember_speech_on';
  static const modelKey = 'ember_speech_model';
  static const whenKey = 'ember_speech_when';
  static const paceKeyPrefix = 'ember_speech_pace_';

  static Future<SpeechSettings> read(KeyValueStore store) async {
    final paces = <String, SpeechPace>{};
    for (final m in SpeechModel.values) {
      final raw = await store.get('$paceKeyPrefix${m.name}');
      if (raw is List) {
        paces[m.name] = SpeechPace([
          for (final v in raw) ?double.tryParse('$v'),
        ]);
      }
    }
    return SpeechSettings(
      on: await store.getBool(onKey) ?? false,
      model:
          SpeechModel.byName(await store.getString(modelKey)) ??
          SpeechModel.accurate,
      when: switch (await store.getString(whenKey)) {
        'newClips' => SpeechWhen.newClips,
        _ => SpeechWhen.asked,
      },
      paces: paces,
    );
  }
}

/// Read in main before the first frame, so new clips arriving at start-up
/// are seen with the user's own choice.
final initialSpeechSettingsProvider = Provider<SpeechSettings>(
  (ref) => const SpeechSettings(),
);

final speechSettingsProvider =
    NotifierProvider<SpeechSettingsNotifier, SpeechSettings>(
      SpeechSettingsNotifier.new,
    );

class SpeechSettingsNotifier extends Notifier<SpeechSettings> {
  @override
  SpeechSettings build() => ref.read(initialSpeechSettingsProvider);

  Future<void> setOn(bool on) => _save(state.copyWith(on: on));

  Future<void> setModel(SpeechModel model) =>
      _save(state.copyWith(model: model));

  Future<void> setWhen(SpeechWhen when) => _save(state.copyWith(when: when));

  /// One more clip measured with [model].
  Future<void> measured(
    SpeechModel model, {
    required Duration audio,
    required Duration took,
  }) {
    final next = state.paceOf(model).add(audio: audio, took: took);
    return _save(state.copyWith(paces: {...state.paces, model.name: next}));
  }

  Future<void> _save(SpeechSettings next) async {
    state = next;
    final store = ref.read(keyValueStoreProvider);
    await ref.read(prefsMutexProvider).run(() async {
      await store.setBool(SpeechSettings.onKey, next.on);
      await store.setString(SpeechSettings.modelKey, next.model.name);
      await store.setString(SpeechSettings.whenKey, next.when.name);
      for (final MapEntry(key: name, value: pace) in next.paces.entries) {
        await store.setStringList('${SpeechSettings.paceKeyPrefix}$name', [
          for (final r in pace.recent) r.toStringAsFixed(3),
        ]);
      }
    });
  }
}
