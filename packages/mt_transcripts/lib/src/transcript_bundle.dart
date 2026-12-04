import 'dart:convert';

import 'transcript.dart';

/// Every transcript in one file, for an export the user keeps and an
/// import that restores it on a new phone.
///
/// Kept apart from the settings backup on purpose: that one is rewritten
/// on every change and rotated seven times, and transcripts would multiply
/// its size by seven for no gain.
abstract final class TranscriptBundle {
  static const kind = 'mtf-transcripts';
  static const version = 1;

  /// [summaries] ride along as they are, written by the app that keeps them:
  /// this package does not read them. A file with none is identical to one
  /// written before summaries could be carried.
  static String encode(
    Iterable<Transcript> transcripts, {
    List<Object?> summaries = const [],
  }) => jsonEncode({
    'kind': kind,
    'version': version,
    'transcripts': [for (final t in transcripts) t.toJson()],
    if (summaries.isNotEmpty) 'summaries': summaries,
  });

  /// The summaries [raw] carries, as their own JSON, for the app that keeps
  /// them to read; empty when it is not a transcripts file or holds none.
  static List<Object?> summariesOf(String raw) {
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return const [];
    }
    if (json is! Map || json['kind'] != kind) return const [];
    final list = json['summaries'];
    return list is List ? list : const [];
  }

  /// The transcripts in [raw], or null when it is not a transcripts file at
  /// all — a settings backup picked by mistake, say. Entries this code
  /// cannot read are skipped, not fatal.
  static List<Transcript>? decode(String raw) {
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (json is! Map || json['kind'] != kind) return null;
    final list = json['transcripts'];
    if (list is! List) return null;
    return [for (final entry in list) ?Transcript.fromJson(entry)];
  }
}
