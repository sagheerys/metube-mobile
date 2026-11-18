import 'package:mt_ui/mt_ui.dart';

import '../../data/speech/speech_catalog.dart';
import '../../data/speech/speech_task.dart';

/// "About N minutes" or "about N hours", rounded up to a whole minute so a
/// short clip never reads as nothing.
String speechAbout(MTLocalizations l, Duration d) {
  final minutes = ((d.inSeconds + 59) ~/ 60).clamp(1, 1 << 30);
  if (minutes < 60) return l.desktopSpeechAboutMinutes(minutes);
  return l.desktopSpeechAboutHours((minutes / 60).round());
}

String speechModelName(MTLocalizations l, SpeechModel m) => switch (m) {
  SpeechModel.accurate => l.desktopSpeechModelAccurate,
  SpeechModel.fast => l.desktopSpeechModelFast,
};

String speechModelHint(MTLocalizations l, SpeechModel m) => switch (m) {
  SpeechModel.accurate => l.desktopSpeechModelAccurateHint,
  SpeechModel.fast => l.desktopSpeechModelFastHint,
};

/// The model named in a transcript, by the id written into it; one this
/// version does not offer keeps its id.
String speechModelNameOf(MTLocalizations l, String? id) {
  for (final m in SpeechModel.values) {
    if (m.id == id) return speechModelName(l, m);
  }
  return id ?? '';
}

String speechFailureText(MTLocalizations l, SpeechFailure f) => switch (f) {
  SpeechFailure.noSource => l.desktopSpeechFailedNoSource,
  SpeechFailure.audio => l.desktopSpeechFailedAudio,
  SpeechFailure.engine => l.desktopSpeechFailedEngine,
  SpeechFailure.model => l.desktopSpeechFailedModel,
  SpeechFailure.crashed => l.desktopSpeechFailedCrashed,
};
