import 'package:mt_ai/mt_ai.dart' show hearingModelName;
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

/// The model named in a transcript, by the id written into it. One this
/// version does not offer (a phone's, synced here) reads as the phone
/// names it, not as a file id.
String speechModelNameOf(MTLocalizations l, String? id) {
  for (final m in SpeechModel.values) {
    if (m.id == id) return speechModelName(l, m);
  }
  return hearingModelName(id);
}

/// Whether [id] is one of the speech models this version offers, whose
/// name is a word in the reader's language rather than a Latin id.
bool isOwnSpeechModel(String? id) => SpeechModel.values.any((m) => m.id == id);

String speechFailureText(MTLocalizations l, SpeechFailure f) => switch (f) {
  SpeechFailure.noSource => l.desktopSpeechFailedNoSource,
  SpeechFailure.audio => l.desktopSpeechFailedAudio,
  SpeechFailure.engine => l.desktopSpeechFailedEngine,
  SpeechFailure.model => l.desktopSpeechFailedModel,
  SpeechFailure.crashed => l.desktopSpeechFailedCrashed,
};

/// A clip under way: how far, and how long is left; or, while a clip
/// plays, that it is paused, with the figure it stopped at.
String speechRunningText(
  MTLocalizations l,
  SpeechTask task, {
  required bool held,
}) {
  final percent = task.percent ?? 0;
  if (held) return mtMetaLine([l.desktopSpeechHeld, '$percent%']);
  if (task.left case final left? when percent > 0) {
    return l.desktopSpeechRunningLeft(percent, speechAbout(l, left));
  }
  return l.desktopSpeechRunning(percent);
}
