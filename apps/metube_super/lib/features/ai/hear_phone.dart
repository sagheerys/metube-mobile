import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show TransferCancel;
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../transcripts/transcripts_state.dart';
import 'hear_data.dart';
import 'phone_speech.dart';
import 'phone_speech_files.dart';
import 'translate_data.dart';

/// The longest clip heard on the phone. Nothing is sent, so no reply caps
/// it; the bound is the phone's memory, which holds the whole sound while
/// the model works (about 230 MB for an hour), and the wait: an hour takes
/// some twenty minutes.
const phoneHearMaxMinutes = 60;

/// What hearing on the phone left: what was said, and its translation
/// when one was asked for and made. [translateFailure] says why there is
/// none when the provider was asked and refused or failed; what was said
/// is kept all the same.
typedef HeardOnPhone = ({
  Transcript said,
  Transcript? translated,
  AiFailure? translateFailure,
});

/// How the bar is shared: pulling from the server (when the clip is not on
/// the phone), reading its sound, the model, and the translation.
const _pullPart = 20;
const _readPart = 10;
const _translatePart = 15;

/// Hears [item] with the phone's own model and, when [translate] is asked,
/// a provider is set up and [to] is not the clip's language, has what was
/// said translated. Both are kept as transcripts. Returns null when nobody
/// speaks.
///
/// Throws [AiFailure]: cancelled, one standing for the phone's own
/// failures (`code` `phone_model`, `phone_engine`, `phone_audio`,
/// `phone_busy`), or `server` when the clip could not be pulled, so the
/// job reports them as it does a provider's.
Future<HeardOnPhone?> hearOnPhone(
  Ref ref,
  LibraryItem item,
  String to, {
  required void Function(int percent) onPercent,
  required TransferCancel pull,
  required AiCancel cancel,
  bool translate = true,
}) async {
  final ready = ref.read(phoneSpeechProvider).valueOrNull;
  final engine = ref.read(phoneSpeechEngineProvider);
  if (ready is! PhoneSpeechReady || !ready.files.present) {
    throw AiFailure(AiFailureKind.blockedBySetting, code: 'phone_model');
  }
  if (engine == null) {
    throw AiFailure(AiFailureKind.blockedBySetting, code: 'phone_engine');
  }
  if ((item.duration?.inMinutes ?? 0) >= phoneHearMaxMinutes) {
    throw AiFailure(AiFailureKind.inputTooLong, code: 'phone_length');
  }
  final folder = await hearFolderFor(ref, item.canonicalUrl);
  try {
    return await _hear(
      ref,
      item,
      to,
      folder,
      onPercent,
      pull,
      cancel,
      ready,
      engine,
      translate: translate,
    );
  } finally {
    await removeHeardFolder(folder);
  }
}

Future<HeardOnPhone?> _hear(
  Ref ref,
  LibraryItem item,
  String to,
  Directory folder,
  void Function(int percent) onPercent,
  TransferCancel pull,
  AiCancel cancel,
  PhoneSpeechReady ready,
  PhoneSpeechEngine engine, {
  required bool translate,
}) async {
  final local = item.localPath;
  final pulled = local == null || !File(local).existsSync();
  final start = pulled ? _pullPart : 0;
  final String source;
  if (pulled) {
    final server = item.serverFilename;
    final api = ref.read(apiClientProvider);
    if (server == null || api == null) {
      throw AiFailure(AiFailureKind.unreachable, code: 'server');
    }
    final ext = server.contains('.') ? server.split('.').last : 'mp4';
    source = await pullForHearing(
      api,
      server,
      '${folder.path}/clip.$ext',
      pull,
      (share) => onPercent((share * _pullPart).floor()),
      whole: true,
    );
  } else {
    source = local;
  }
  final translator = !translate || to == 'en' ? null : await translatorFor(ref);
  final end = translator == null ? 100 : 100 - _translatePart;
  final ({String json, Duration length}) heard;
  try {
    if (cancel.isCancelled) throw const PhoneSpeechFailed('cancelled');
    heard = await engine.hear(
      source,
      pcm: '${folder.path}/sound.pcm',
      model: ready.files.model.path,
      voice: ready.files.voice.path,
      onProgress: (stage, share) => onPercent(switch (stage) {
        PhoneSpeechStage.read => start + (share * _readPart).floor(),
        PhoneSpeechStage.hear =>
          start + _readPart + (share * (end - start - _readPart)).floor(),
      }),
    );
  } on PhoneNoSound {
    return null;
  } on PhoneSpeechFailed catch (e) {
    throw switch (e.reason) {
      'cancelled' => AiFailure(AiFailureKind.cancelled),
      'engine' => AiFailure(
        AiFailureKind.blockedBySetting,
        code: 'phone_engine',
      ),
      'model' => AiFailure(AiFailureKind.blockedBySetting, code: 'phone_model'),
      // Only one clip is heard at a time, so this is not met in use; said
      // as what it is all the same, not as sound that could not be read.
      'busy' => AiFailure(AiFailureKind.blockedBySetting, code: 'phone_busy'),
      _ => AiFailure(AiFailureKind.unreachable, code: 'phone_audio'),
    };
  } finally {
    if (pulled) await removeHeardFile(File(source));
  }
  if (cancel.isCancelled) throw AiFailure(AiFailureKind.cancelled);
  final speech = HeardSpeech.parse(heard.json);
  if (speech == null) {
    throw AiFailure(AiFailureKind.unreachable, code: 'phone_audio');
  }
  if (speech.isSilent) return null;
  final said = Transcript(
    canonicalUrl: item.canonicalUrl,
    language: speech.language,
    source: Transcript.speech,
    fetchedAt: DateTime.now().toUtc(),
    segments: speech.segments,
    // Current, so no reader tries to read it again from a subtitle file it
    // never came from.
    reader: SubtitleParser.version,
    model: phoneSpeechModel.id,
  );
  final service = ref.read(transcriptsServiceProvider);
  await service.save(said, fetched: true);
  if (translator == null || to == said.language) {
    return (said: said, translated: null, translateFailure: null);
  }
  try {
    final translated = await translator.translate(
      clip: translateClipOf([item], item.canonicalUrl),
      title: item.title,
      source: said,
      to: to,
      terms: ref.read(translateWishesProvider).valueOrNull?.terms ?? const [],
      cancel: cancel,
      onProgress: (done, total) =>
          onPercent(total == 0 ? end : end + done * _translatePart ~/ total),
    );
    await service.save(translated, fetched: true);
    return (said: said, translated: translated, translateFailure: null);
  } on AiFailure catch (f) {
    if (f.kind == AiFailureKind.cancelled) rethrow;
    return (said: said, translated: null, translateFailure: f);
  }
}
