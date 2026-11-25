import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../appearance_data.dart';
import '../transcripts_data.dart';
import 'card_data.dart';
import 'provider_data.dart';
import 'translate_data.dart';

/// What a library batch does to each of its clips.
enum BatchTask {
  summary('summary'),
  translation('translation');

  const BatchTask(this.job);

  /// The queue's task name for its jobs.
  final String job;

  static BatchTask? ofJob(String job) =>
      values.where((t) => t.job == job).firstOrNull;
}

/// Where a batch was asked from: the whole library, a folder or a list.
/// [scope] finds its progress line again; [label] is the name shown.
typedef BatchWhere = ({String scope, String label});

/// What a batch would do before it is asked: how many clips, which are
/// left out and why, and about what it costs.
final class BatchPlan {
  const BatchPlan({
    required this.task,
    required this.where,
    required this.language,
    required this.clips,
    required this.urls,
    required this.had,
    required this.noText,
    required this.private,
    required this.input,
    required this.output,
    required this.host,
    required this.model,
  });

  final BatchTask task;
  final BatchWhere where;

  /// The card's language, or the translation's target.
  final String language;

  /// Clips in the folder, the list or the library.
  final int clips;

  /// The clips it would work on, in order.
  final List<String> urls;

  /// Left out: a summary in that language already, or a text in the
  /// target language already.
  final int had;

  /// Left out: nothing to read (no text kept on this computer, and for a
  /// summary no screen text either).
  final int noText;

  /// Left out: in a private folder or with a private tag, and the
  /// provider is outside the home.
  final int private;
  final int input;
  final int output;
  final String host;
  final String model;

  int get tokens => input + output;
  int get skipped => had + noText + private;

  /// The same plan for another model the user chose in its dialog. The
  /// count of tokens stays: it is the clips' text, whatever reads it.
  BatchPlan withModel(String other) => BatchPlan(
    task: task,
    where: where,
    language: language,
    clips: clips,
    urls: urls,
    had: had,
    noText: noText,
    private: private,
    input: input,
    output: output,
    host: host,
    model: other,
  );
}

/// Above this a batch is said to be large, with the reason, before it is
/// asked: a warning, not a block.
const batchLargeTokens = 50000;

/// "Try on five": the sample a batch can run first.
const batchTrialSize = 5;

/// What summarising or translating [clips] would take, from what this
/// computer keeps: texts already fetched, not the server's subtitles,
/// which would mean a request per clip before anything is asked. Null
/// when no provider would do it.
Future<BatchPlan?> planBatch(
  Ref ref,
  BatchTask task,
  List<LibraryItem> clips, {
  required BatchWhere where,
  String? to,
}) async {
  final settings = ref.read(aiProviderStateProvider).valueOrNull?.settings;
  final provider = await ref.read(aiProviderStateProvider.notifier).provider();
  final store = ref.read(transcriptStoreProvider);
  if (settings == null || provider == null || store == null) return null;
  final String language = to ?? ref.read(cardLanguageProvider);
  final readers = readerLanguages(ref.read(appearanceProvider).locale);
  final CardMaker? maker;
  final TranscriptTranslator? translator;
  final String? model;
  switch (task) {
    case BatchTask.summary:
      maker = await cardMakerFor(ref);
      translator = null;
      model = ref.read(cardProviderProvider)?.model;
    case BatchTask.translation:
      maker = null;
      translator = await translatorFor(ref);
      model = ref.read(translateModelProvider);
  }
  if ((maker == null && translator == null) || model == null) return null;
  final cards = task == BatchTask.summary
      ? await ref.read(cardUrlsProvider.future)
      : const <String>{};
  final wishes = await ref.read(summaryWishesProvider.future);
  final terms = ref.read(translateWishesProvider).valueOrNull?.terms ?? [];
  // One pass over the kept texts. Asking the store clip by clip opens and
  // parses every file once per clip, which on a library of a thousand
  // clips and a few hundred texts runs for minutes.
  final byClip = <String, List<Transcript>>{};
  await for (final t in store.readAll()) {
    (byClip[t.canonicalUrl] ??= []).add(t);
  }
  final urls = <String>[];
  var had = 0, noText = 0, private = 0, input = 0, output = 0;
  for (final clip in clips) {
    final url = clip.canonicalUrl;
    final kept = byClip[url] ?? const <Transcript>[];
    if (task == BatchTask.summary) {
      if (cards.contains(url)) {
        had++;
        continue;
      }
    } else if (kept.any(
      (t) => Transcript.baseLanguage(t.language) == language,
    )) {
      had++;
      continue;
    }
    final text = batchTextOf(kept, readers);
    final screen = task == BatchTask.summary
        ? await ref.read(summaryScreenForProvider(url).future)
        : null;
    final source = task == BatchTask.translation
        ? translationSource(kept)
        : null;
    if ((task == BatchTask.summary && text == null && screen == null) ||
        (task == BatchTask.translation && source == null)) {
      noText++;
      continue;
    }
    final ref0 = AiClipRef(
      canonicalUrl: url,
      folder: clip.topFolder,
      tags: clip.tags,
    );
    if (!settings.local && await provider.keepsHome(ref0)) {
      private++;
      continue;
    }
    urls.add(url);
    if (maker != null) {
      final e = await maker.estimate(
        text,
        screen: screen,
        language: language,
        wishes: wishes,
      );
      input += e.input;
      output += e.output;
    } else if (source != null) {
      final e = await translator!.estimate(source, language, terms: terms);
      input += e.input;
      output += e.output;
    }
  }
  return BatchPlan(
    task: task,
    where: where,
    language: language,
    clips: clips.length,
    urls: urls,
    had: had,
    noText: noText,
    private: private,
    input: input,
    output: output,
    host: settings.endpoint.host,
    model: model,
  );
}

/// The text a summary reads, as the clip's panel picks it: the reader's
/// language first, else what was spoken.
Transcript? batchTextOf(List<Transcript> kept, List<String> readers) {
  for (final language in readers) {
    for (final t in kept) {
      if (t.isEmpty) continue;
      if (Transcript.baseLanguage(t.language) == language) return t;
    }
  }
  return kept.where((t) => t.isSpeech && !t.isEmpty).firstOrNull;
}
