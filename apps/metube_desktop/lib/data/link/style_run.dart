import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../screen/screen_data.dart';
import '../speech/speech_engine.dart';
import '../transcripts_data.dart';
import 'style_pictures.dart';

/// A clip's fingerprints, and how many of the engine's lines were lost.
typedef StyleScan = ({int lengthMs, List<StyleFingerprint> prints, int lost});

/// Reads every frame's fingerprint of [source].
typedef StyleScanner = Future<StyleScan?> Function({
  required String source,
  required Map<String, String> headers,
  required File stop,
  void Function(int percent)? onProgress,
});

/// Takes one frame at each of [moments] into [into].
typedef MomentTaker = Future<int> Function({
  required String source,
  required Map<String, String> headers,
  required List<int> moments,
  required Directory into,
  required File stop,
});

/// The Windows parts, overridden in main; null (tests without them)
/// measures nothing.
final styleScannerProvider = Provider<StyleScanner?>((ref) => null);
final momentTakerProvider = Provider<MomentTaker?>((ref) => null);

/// Measures one clip's style after it was prepared, and writes its card
/// and bursts beside its frames, to be erased with them.
///
/// Everything is worked out here, offline: the scene changes from the
/// engine's fingerprints, bursts of frames around the clearest of them,
/// the main colours from the frames already taken, the silence from the
/// sound, and the pace of speech and the writing on screen from what the
/// library already keeps. A part that cannot be measured is left out of
/// the card, never guessed.
Future<PreparePart> runStyle(
  Ref ref, {
  required LibraryItem item,
  required PrepareStatus status,
  required PrepareFiles files,
  required ({String url, Map<String, String> headers}) source,
  required File stop,
  required void Function(int percent) progress,
}) async {
  final scanner = ref.read(styleScannerProvider);
  final taker = ref.read(momentTakerProvider);
  if (scanner == null || taker == null) return PreparePart.off;
  if (status.frames.isEmpty) return PreparePart.none;
  final clip = status.clip;

  final scan = await scanner(
    source: source.url,
    headers: source.headers,
    stop: stop,
    onProgress: (p) => progress(p * 60 ~/ 100),
  );
  if (scan == null) {
    return stop.existsSync() ? PreparePart.failed : PreparePart.none;
  }
  final changes = styleChanges(scan.prints);
  final bursts = styleBursts(changes, scan.lengthMs);

  final raw = Directory('${files.folderOf(clip).path}\\burstraw');
  try {
    if (raw.existsSync()) await raw.delete(recursive: true);
    await taker(
      source: source.url,
      headers: source.headers,
      moments: [for (final b in bursts) ...b],
      into: raw,
      stop: stop,
    );
    if (stop.existsSync()) return PreparePart.failed;
    progress(80);
    final written = await writeBursts(raw, bursts, files, clip);
    if (written < bursts.length) return PreparePart.failed;
  } finally {
    if (raw.existsSync()) await raw.delete(recursive: true);
  }
  progress(85);

  final colours = styleColours(
    await framePixels([
      for (final ms in status.frames) files.frameOf(clip, ms),
    ]),
  );
  progress(90);
  final silence = await _silence(ref, source, files, clip, stop);
  progress(98);

  final url = item.canonicalUrl;
  final kept =
      await ref.read(transcriptStoreProvider)?.readFor(url) ?? const [];
  final spoken = _spokenOf(kept);
  final screen = await ref.read(screenStoreProvider)?.read(url);
  await files.writeStyle(
    clip,
    StyleCard(
      lengthMs: scan.lengthMs,
      changes: [for (final c in changes) c.ms],
      bursts: bursts,
      words: spoken == null ? null : styleWords(spoken),
      screen: screen == null
          ? null
          : StyleScreen(lines: screenLines(screen.lines)),
      colours: colours,
      silencePercent: silence,
      speechPercent: spoken == null
          ? null
          : speechPercent(spoken.segments, scan.lengthMs),
    ),
  );
  progress(100);
  return PreparePart.done;
}

/// What was said, in the speaker's own words: the platform's text or the
/// computer's transcription, one that times each word first. A translation
/// is not how the clip is spoken.
Transcript? _spokenOf(List<Transcript> kept) {
  final own = [
    for (final t in kept)
      if (t.source != Transcript.translation) t,
  ];
  for (final t in own) {
    if (t.segments.any((s) => s.words?.isNotEmpty ?? false)) return t;
  }
  return own.firstOrNull;
}

/// The share of the clip that is silent, from its sound read again as the
/// speech model reads it; null when it cannot be read.
Future<int?> _silence(
  Ref ref,
  ({String url, Map<String, String> headers}) source,
  PrepareFiles files,
  String clip,
  File stop,
) async {
  final extract = ref.read(audioExtractorProvider);
  if (extract == null) return null;
  final wav = File('${files.folderOf(clip).path}\\style.wav');
  try {
    final outcome = await extract(
      source: source.url,
      headers: source.headers,
      into: wav,
      stop: stop,
    );
    if (outcome != AudioOutcome.done) return null;
    final bytes = await wav.readAsBytes();
    if (bytes.length <= _wavHeader) return null;
    final samples = Int16List.sublistView(
      Uint8List.fromList(
        bytes.sublist(
          _wavHeader,
          bytes.length - (bytes.length - _wavHeader) % 2,
        ),
      ),
    );
    return silencePercent(samples, 16000);
  } on FileSystemException {
    return null;
  } finally {
    if (wav.existsSync()) await wav.delete();
  }
}

const _wavHeader = 44;
