import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How taking a clip's frames ended.
enum FrameOutcome {
  done,

  /// Sound alone: there is no screen to read.
  noPicture,

  /// The server or the file failed.
  failed,

  stopped,
}

/// Writes frames of [source] into [into], each named by its millisecond.
typedef FrameTaker = Future<FrameOutcome> Function({
  required String source,
  required Map<String, String> headers,
  required Directory into,
  required File stop,
  void Function(int done, int total)? onProgress,
});

/// Reads the text in [pictures] with the system's readers for [languages];
/// returns the readers' JSON, or null when the reader could not run.
typedef ScreenOcr = Future<String?> Function({
  required List<File> pictures,
  required List<String> languages,
  required Directory work,
  void Function(int done)? onProgress,
});

/// The reading languages Windows has installed, as base tags (`ar`, `en`).
typedef OcrLanguages = Future<Set<String>> Function();

/// The Windows parts, overridden in main; null (tests without them) reads
/// nothing.
final frameTakerProvider = Provider<FrameTaker?>((ref) => null);
final screenOcrProvider = Provider<ScreenOcr?>((ref) => null);
final ocrLanguagesProvider = Provider<OcrLanguages?>((ref) => null);
