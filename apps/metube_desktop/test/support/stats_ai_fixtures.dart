import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metube_desktop/data/ai/auto_tags_data.dart';
import 'package:metube_desktop/data/ai/batch_jobs.dart';
import 'package:metube_desktop/data/ai/batch_plan.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

// The statistics page with AI set up, for its own tests and the window
// matrix: a provider, summaries, translations, the AI's tags and a month
// of use, nothing read from disk.

const _mb = 1024 * 1024;

String statsUrl(String id) => 'https://youtu.be/$id';

LibraryItem statsClip(
  String id, {
  String? title,
  List<String> tags = const [],
}) => LibraryItem(
  canonicalUrl: statsUrl(id),
  title: title ?? 'Clip $id',
  uploader: 'Rivers',
  onServer: true,
  sizeBytes: 100 * _mb,
  duration: const Duration(minutes: 30),
  timestamp: DateTime(2026, 10, 1),
  tags: tags,
);

const statsA = 'aaaaaaaaaaa';
const statsB = 'bbbbbbbbbbb';
const statsC = 'ccccccccccc';
const statsD = 'ddddddddddd';

final statsItems = [
  statsClip(statsA, tags: ['Coffee']),
  statsClip(statsB, tags: ['Coffee']),
  statsClip(statsC),
  statsClip(statsD),
];

final statsSettings = AiProviderSettings(
  templateId: 'deepseek',
  address: 'https://api.deepseek.com',
  addedAt: DateTime(2026, 11, 25),
);

/// A provider with a monthly cap, nothing read from storage.
final class _Provider extends AiProviderController {
  @override
  Future<AiProviderState> build() async => AiProviderState(
    settings: statsSettings,
    budget: const AiBudget(tokens: 500000),
  );
}

/// The batches with no queue, and what each plan was asked for.
final class StatsPlans extends BatchJobs {
  final asked = <(BatchTask, int, String)>[];

  @override
  BatchesState build() => (views: const [], stop: null);

  @override
  Future<BatchPlan?> plan(
    BatchTask task,
    List<LibraryItem> clips, {
    required BatchWhere where,
    String? to,
  }) async {
    asked.add((task, clips.length, where.scope));
    return BatchPlan(
      task: task,
      where: where,
      language: 'en',
      clips: clips.length,
      urls: [for (final c in clips.skip(1)) c.canonicalUrl],
      had: 1,
      noText: 0,
      private: 0,
      input: 20000,
      output: 1500,
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
    );
  }
}

final class _TagsOn extends AutoTagsOn {
  @override
  Future<bool> build() async => true;
}

Transcript _translation(String url, String language) => Transcript(
  canonicalUrl: url,
  language: language,
  source: Transcript.translation,
  fetchedAt: DateTime(2026, 11, 1),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 3),
      text: 'x',
    ),
  ],
);

/// AI set up and on. By default clip a has a summary, b an Arabic
/// translation, and c the AI's tag "Woodwork".
List<Override> statsWithAi(
  StatsPlans plans, {
  Set<String>? summarized,
  Map<String, List<String>>? translations,
  Map<String, List<String>>? autoTags,
}) {
  final tags =
      autoTags ??
      {
        statsUrl(statsC): ['Woodwork'],
      };
  final index = TranscriptIndex();
  for (final MapEntry(key: url, value: languages)
      in (translations ??
              {
                statsUrl(statsB): ['ar'],
              })
          .entries) {
    for (final language in languages) {
      index.add(_translation(url, language));
    }
  }
  return [
    aiProviderStateProvider.overrideWith(_Provider.new),
    cardProviderProvider.overrideWithValue(
      CardProvider(statsSettings, 'deepseek-flash'),
    ),
    cardUrlsProvider.overrideWith(
      (ref) async => summarized ?? {statsUrl(statsA)},
    ),
    aiUsageProvider.overrideWith(
      (ref) async => const AiMonth(
        {
          'summary': AiTally(input: 30000, output: 900),
          'translation': AiTally(input: 10000, output: 300),
        },
        // No price for the model: no amount is guessed.
        {'deepseek-flash': AiTally(input: 40000, output: 1200)},
      ),
    ),
    batchJobsProvider.overrideWith(() => plans),
    autoTagsOnProvider.overrideWith(_TagsOn.new),
    autoTagModelProvider.overrideWithValue('deepseek-flash'),
    autoTagViewProvider.overrideWith(
      (ref) async => AutoTagView(
        words: {
          for (final name in tags.values.expand((n) => n))
            'w:$name': AutoTagWord(id: 'w:$name', name: name),
        },
        byClip: {
          for (final MapEntry(key: url, value: names) in tags.entries)
            url: [
              for (final name in names) AutoTag(id: 'w:$name', confidence: .9),
            ],
        },
      ),
    ),
    transcriptIndexProvider.overrideWith((ref) async => index),
  ];
}
