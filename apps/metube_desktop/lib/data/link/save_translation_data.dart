import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../transcripts_data.dart';
import 'save_pending.dart';

/// The name kept for a translation from an assistant that gave none.
const _unnamed = 'MCP';

/// [request]'s translation as it would be kept for [item] now: each line
/// on the times of the line it translates, and joined with the part of an
/// earlier translation by an assistant it does not cover. Null when there
/// is nothing to keep it in, or no line of it is left.
Future<TranslationCheck?> checkTranslation(
  Ref ref,
  SaveRequest request,
  LibraryItem item,
) async {
  final draft = request.translation;
  final store = ref.read(transcriptStoreProvider);
  if (draft == null || store == null) return null;
  final url = item.canonicalUrl;
  final kept = await store.readFor(url);
  final base = translationSource([
    for (final t in kept)
      if (t.language == draft.from) t,
  ]);
  final existing = kept
      .where(
        (t) => t.language == request.name && t.source == Transcript.assistant,
      )
      .firstOrNull;
  final lines = timedLines(draft, base?.segments ?? const [], item.duration);
  if (lines.isEmpty) return null;
  final first = lines.first.start, last = lines.last.start;
  final segments = [
    for (final s in existing?.segments ?? const <TranscriptSegment>[])
      if (s.start < first || s.start > last) s,
    ...lines,
  ]..sort((a, b) => a.start.compareTo(b.start));
  return TranslationCheck(
    transcript: Transcript(
      canonicalUrl: url,
      language: request.name,
      source: Transcript.assistant,
      fetchedAt: DateTime.now().toUtc(),
      segments: segments,
      model: shownAssistant(request.assistant ?? _unnamed),
      from: draft.from,
    ),
    lines: lines.length,
    existing: existing,
  );
}

/// [draft]'s lines as segments. Each takes the times of the line of
/// [base] it translates, found by its second in their order; a line
/// without one runs from its second until the next line, as screen text
/// does.
List<TranscriptSegment> timedLines(
  TranslationDraft draft,
  List<TranscriptSegment> base,
  Duration? length,
) {
  final bySecond = <int, List<TranscriptSegment>>{};
  for (final s in base) {
    if (s.text.trim().isEmpty) continue;
    (bySecond[s.start.inSeconds] ??= []).add(s);
  }
  final out = <TranscriptSegment>[];
  for (final (i, line) in draft.lines.indexed) {
    final same = bySecond[line.at];
    final from = same == null || same.isEmpty ? null : same.removeAt(0);
    final start = from?.start ?? Duration(seconds: line.at);
    final next = i + 1 < draft.lines.length
        ? Duration(seconds: draft.lines[i + 1].at)
        : null;
    final end =
        from?.end ??
        (next != null && next > start
            ? next
            : _capped(start + const Duration(seconds: 4), length));
    out.add(TranscriptSegment(start: start, end: end, text: line.text));
  }
  return out;
}

Duration _capped(Duration end, Duration? length) =>
    length != null && length > Duration.zero && end > length ? length : end;

/// Keeps [save]'s translation as its clip's text from the assistant, in
/// its language, and sends it to the other devices with the rest.
Future<SaveOutcome> saveTranslation(Ref ref, PendingSave save) async {
  final store = ref.read(transcriptStoreProvider);
  final check = save.translation;
  if (store == null || check == null) return const SaveGone();
  await keepTranscript(ref, store, check.transcript, fetched: true);
  final url = check.transcript.canonicalUrl;
  ref
    ..invalidate(clipSourcesProvider(url))
    ..invalidate(transcriptLanguagesProvider(url));
  unawaited(
    ref
        .read(loggerProvider)
        .log('translation request kept: ${check.lines} lines', tag: 'link'),
  );
  return SaveDone(added: check.lines);
}
