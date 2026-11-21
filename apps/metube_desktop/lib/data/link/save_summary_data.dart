import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../ai/card_data.dart';
import '../ai/privacy_data.dart';
import '../transcripts_data.dart';
import 'save_pending.dart';

/// The name kept for a summary from an assistant that gave none.
const _unnamed = 'MCP';

/// [request]'s summary as it would be saved for [item] now, checked as a
/// card a model wrote is checked: against the clip's own text, its length,
/// and the language summaries are shown in. Null when it may not be shown:
/// written for another language than the app's, over a summary the user
/// edited (which nothing replaces), or with nothing left after the checks.
Future<SummaryCheck?> checkSummary(
  Ref ref,
  SaveRequest request,
  LibraryItem item,
) async {
  final draft = request.summary;
  final store = ref.read(aiArtifactStoreProvider);
  if (draft == null || store == null) return null;
  final language = request.name;
  if (language != ref.read(cardLanguageProvider)) {
    _log(ref, 'summary request dropped: written for another language');
    return null;
  }
  final url = item.canonicalUrl;
  final existing = await store.read(ArtifactId(ClipCard.kind, url, language));
  if (existing != null && existing.edited) {
    _log(ref, 'summary request dropped: the summary was edited by hand');
    return null;
  }
  Transcript? transcript;
  try {
    transcript = await ref.read(
      transcriptForProvider((
        canonicalUrl: url,
        serverFilename: item.serverFilename,
      )).future,
    );
  } on Object {
    // No text to hold it to: the summary still shows, without addresses.
    transcript = null;
  }
  final text = transcript == null || transcript.isEmpty
      ? null
      : TextPack.of(transcript.segments).whole.text;
  final card = cardFromDraft(
    draft,
    sent: text ?? '',
    duration: item.duration ?? Duration.zero,
    basis: text == null
        ? CardBasis(source: CardBasis.fromAssistant, language: language)
        : CardBasis(source: transcript!.source, language: transcript.language),
    language: language,
  );
  if (card == null) {
    _log(ref, 'summary request dropped: it did not pass the checks');
    return null;
  }
  return SummaryCheck(
    card: card,
    textPrint: text == null ? null : printOfText(text),
    existing: existing,
  );
}

/// Saves [save]'s summary as its clip's card. A card the clip has is
/// replaced only with [replace], and kept as the previous version; one the
/// user edited never is.
Future<SaveOutcome> saveSummary(
  Ref ref,
  PendingSave save, {
  required bool replace,
}) async {
  final store = ref.read(aiArtifactStoreProvider);
  final check = save.summary;
  if (store == null || check == null) return const SaveGone();
  final url = save.items.single.canonicalUrl;
  // The app's own summary of the clip finishes first, then the user
  // chooses between the two.
  if (ref.read(cardJobsProvider)[url]?.busy ?? false) return const SaveBusy();
  final id = ArtifactId(ClipCard.kind, url, save.request.name);
  final now = await store.read(id);
  if (now != null && now.edited) return const SaveGone();
  // A card appeared since the request was shown: it is looked at again.
  if (now != null && !replace) return const SaveChanged();
  final who = shownAssistant(save.request.assistant ?? _unnamed);
  try {
    await store.write(
      Artifact(
        id: id,
        model: who,
        createdAt: DateTime.now().toUtc(),
        data: check.card.toJson(),
        textPrint: check.textPrint,
        assistant: who,
      ),
    );
  } on ArtifactEditedError {
    return const SaveGone();
  }
  ref
    ..invalidate(clipCardProvider(url))
    ..invalidate(cardUrlsProvider)
    ..invalidate(aiMadeProvider);
  return SaveDone(added: 1, replaced: now == null ? null : id);
}

void _log(Ref ref, String line) =>
    unawaited(ref.read(loggerProvider).log(line, tag: 'link'));
