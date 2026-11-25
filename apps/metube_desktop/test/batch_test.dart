import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/batch_jobs.dart';
import 'package:metube_desktop/data/ai/batch_plan.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
import 'package:metube_desktop/data/ai/folder_rules.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

String _u(String id) => 'https://www.youtube.com/watch?v=$id';

Transcript _text(String url) => Transcript(
  canonicalUrl: url,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 24),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 20),
      text: 'One disk means one point of failure.',
    ),
  ],
);

LibraryItem _clip(String id, {String folder = 'Courses'}) => LibraryItem(
  canonicalUrl: _u(id),
  title: 'Lesson $id',
  onServer: true,
  serverFilename: '$folder/$id.mp4',
  duration: const Duration(minutes: 5),
  timestamp: DateTime(2026, 11, 24),
);

/// The texts folder, counting how often it is read through.
final class _CountingTexts extends TranscriptStore {
  _CountingTexts(super.root);

  var passes = 0;

  @override
  Stream<Transcript> readAll() {
    passes++;
    return super.readAll();
  }
}

/// A provider that answers every request with a card, and counts them.
final class _Cards implements AiTransport {
  var asked = 0;

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    asked++;
    return AiHttpResponse(
      status: 200,
      contentType: 'application/json',
      body: jsonEncode({
        'object': 'chat.completion',
        'model': 'deepseek-flash',
        'choices': [
          {
            'message': {
              'role': 'assistant',
              'content': jsonEncode({
                'summary': 'An episode on one disk being one point of failure.',
                'points': [],
                'chapters': [],
                'type': 'tutorial',
                'tags': [],
                'mentions': [],
              }),
            },
            'finish_reason': 'stop',
          },
        ],
        'usage': {'prompt_tokens': 90, 'completion_tokens': 30},
      }),
    );
  }
}

void main() {
  late Directory dir;
  late ArtifactStore results;
  late TranscriptStore texts;
  late MemoryKeyValueStore kv;
  late MemorySecretStore secrets;
  late _Cards wire;
  final sep = Platform.pathSeparator;
  final clips = [
    _clip('a1'),
    _clip('a2'),
    _clip('a3'),
    _clip('k1', folder: 'Kids'),
  ];

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('ember_batch');
    results = ArtifactStore(Directory('${dir.path}${sep}results'));
    texts = TranscriptStore(Directory('${dir.path}${sep}texts'));
    kv = MemoryKeyValueStore();
    secrets = MemorySecretStore();
    wire = _Cards();
    final store = AiProviderStore(
      store: kv,
      secrets: secrets,
      mutex: PrefsMutex(),
      prefix: 'ember_',
    );
    await store.save(
      AiProviderSettings(
        templateId: 'deepseek',
        address: AiTemplates.deepSeek.address,
        addedAt: DateTime(2026, 11, 24),
        models: const {
          AiTask.summary: 'deepseek-flash',
          AiTask.translation: 'deepseek-flash',
        },
      ),
      key: AiSecret('sk-test0000aaaa1111bbbb2222'),
    );
    await store.setPrivate(const PrivateList(folders: {'Kids'}));
    for (final id in ['a1', 'a2', 'k1']) {
      await texts.write(_text(_u(id)));
    }
  });
  tearDown(() async {
    for (var i = 0; i < 50; i++) {
      try {
        return dir.deleteSync(recursive: true);
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }
  });

  ProviderContainer open({TranscriptStore? store, AiLedger? ledger}) {
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(kv),
        secretStoreProvider.overrideWithValue(secrets),
        aiTransportProvider.overrideWithValue((_) => wire),
        aiArtifactStoreProvider.overrideWithValue(results),
        transcriptStoreProvider.overrideWithValue(store ?? texts),
        aiLedgerProvider.overrideWithValue(ledger),
        aiQueueProvider.overrideWithValue(
          AiQueue(File('${dir.path}${sep}queue.json')),
        ),
        libraryItemsProvider.overrideWith((ref) async => clips),
        cardLanguageProvider.overrideWithValue('en'),
        summaryScreenForProvider.overrideWith((ref, url) async => null),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${dir.path}${sep}log.txt'),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  const BatchWhere courses = (scope: 'folder:Courses', label: 'Courses');

  Future<void> settle(ProviderContainer c, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test('**the guard**: the plan says which clips are left out and why: a '
      'summary already, no text, a private folder', () async {
    final c = open();
    await c.read(aiProviderStateProvider.future);
    await results.write(
      Artifact(
        id: ArtifactId(ClipCard.kind, _u('a2'), 'en'),
        model: 'deepseek-flash',
        createdAt: DateTime(2026, 11, 24),
        data: const {'summary': 'Kept.'},
      ),
    );
    final plan = (await c
        .read(batchJobsProvider.notifier)
        .plan(BatchTask.summary, clips, where: courses))!;
    expect(plan.clips, 4);
    expect(plan.urls, [_u('a1')]);
    expect(plan.had, 1);
    expect(plan.noText, 1);
    expect(plan.private, 1);
    expect(plan.tokens, greaterThan(0));
    expect(wire.asked, 0, reason: 'nothing is sent to plan');
  });

  test('**the guard**: the plan reads the kept texts once, not once per '
      'clip: a library of a thousand clips planned for minutes', () async {
    final counting = _CountingTexts(texts.root);
    final c = open(store: counting);
    await c.read(aiProviderStateProvider.future);
    final plan = (await c
        .read(batchJobsProvider.notifier)
        .plan(BatchTask.summary, clips, where: courses))!;
    expect(plan.urls, hasLength(2));
    expect(counting.passes, 1);
  });

  test('**the guard**: a batch summarises its clips one after another and '
      'counts them; nothing private leaves', () async {
    final c = open();
    await c.read(aiProviderStateProvider.future);
    final jobs = c.read(batchJobsProvider.notifier);
    final plan = (await jobs.plan(BatchTask.summary, clips, where: courses))!;
    await jobs.start(plan);
    await settle(c, () {
      final v = c.read(batchJobsProvider).views;
      return v.isNotEmpty && v.single.counts.finished;
    });
    final view = c.read(batchJobsProvider).views.single;
    // a1 and a2 have texts; a3 has none, and k1 is in a private folder.
    expect(view.counts.done, 2);
    expect(wire.asked, 2);
    expect(
      await results.read(ArtifactId(ClipCard.kind, _u('a1'), 'en')),
      isNotNull,
    );
    expect(
      await results.read(ArtifactId(ClipCard.kind, _u('k1'), 'en')),
      isNull,
    );
  });

  test('**the guard**: a batch closed halfway goes on by itself when the app '
      'opens again', () async {
    final first = open();
    await first.read(aiProviderStateProvider.future);
    final jobs = first.read(batchJobsProvider.notifier);
    await texts.write(_text(_u('a3')));
    final plan = (await jobs.plan(BatchTask.summary, clips, where: courses))!;
    expect(plan.urls, hasLength(3));
    // Paused at once, as if the app closed before any clip ran.
    final queue = first.read(aiQueueProvider)!;
    await queue.addBatch(
      task: plan.task.job,
      scope: plan.where.scope,
      label: plan.where.label,
      language: plan.language,
      host: plan.host,
      model: plan.model,
      urls: plan.urls,
    );
    first.dispose();

    final again = open();
    await again.read(aiProviderStateProvider.future);
    again.read(batchJobsProvider);
    await settle(again, () {
      final v = again.read(batchJobsProvider).views;
      return v.isNotEmpty && v.single.counts.finished;
    });
    expect(again.read(batchJobsProvider).views.single.counts.done, 3);
    expect(wire.asked, 3);
  });

  test('**the guard**: the monthly cap holds a batch before anything is '
      'sent, and raising the cap lets it go on', () async {
    final ledger = AiLedger(File('${dir.path}${sep}ledger.json'));
    final c = open(ledger: ledger);
    await c.read(aiProviderStateProvider.future);
    await c.read(aiProviderStateProvider.notifier).setBudget(1000);
    await ledger.record(
      task: 'summary',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
      usage: const AiUsage(input: 900, output: 200),
    );
    final jobs = c.read(batchJobsProvider.notifier);
    final plan = (await jobs.plan(BatchTask.summary, clips, where: courses))!;
    await jobs.start(plan);
    await settle(c, () => c.read(batchJobsProvider).stop != null);
    expect(wire.asked, 0);
    expect(c.read(batchJobsProvider).stop?.blockedBy, AiBlockedBy.monthlyCap);
    expect(c.read(batchJobsProvider).views.single.counts.waiting, 2);
    await c.read(aiProviderStateProvider.notifier).setBudget(null);
    await settle(c, () {
      final v = c.read(batchJobsProvider).views;
      return v.isNotEmpty && v.single.counts.finished;
    });
    expect(c.read(batchJobsProvider).views.single.counts.done, 2);
  });

  Future<void> rule(String since, {int cap = 200000}) => kv.setString(
    FolderRules.key,
    jsonEncode({
      'Courses': {'since': since, 'model': 'deepseek-flash', 'cap': cap},
    }),
  );

  test('**the guard**: a folder\'s rule summarises its new clips that have '
      'a text, by itself, and no other folder\'s', () async {
    await rule('2026-11-01T00:00:00Z');
    final c = open();
    await c.read(aiProviderStateProvider.future);
    c.read(folderRuleWorkProvider);
    await settle(c, () => wire.asked >= 2);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    // a1 and a2 have texts; a3 has none; k1 is in another folder.
    expect(wire.asked, 2);
    for (final id in ['a1', 'a2']) {
      expect(
        await results.read(ArtifactId(ClipCard.kind, _u(id), 'en')),
        isNotNull,
      );
    }
    final spent = await c.read(folderRulesProvider.notifier).spent('Courses');
    expect(spent, greaterThan(0), reason: 'counted against its own cap');
  });

  test('**the guard**: a rule\'s clips count against the day\'s cap on '
      'automatic work; the rest wait for a yes, and run once given', () async {
    await rule('2026-11-01T00:00:00Z');
    await kv.setInt('ember_ai_auto_per_day', 1);
    final c = open();
    await c.read(aiProviderStateProvider.future);
    c.read(folderRuleWorkProvider);
    await settle(c, () => wire.asked >= 1);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(wire.asked, 1);
    expect((await c.read(aiUnfinishedProvider.future)).held, 1);
    await c.read(batchJobsProvider.notifier).approveHeld();
    await settle(c, () => wire.asked >= 2);
    expect(wire.asked, 2);
  });

  test('**the guard**: a rule leaves the clips that came before it, and '
      'stops at its own cap', () async {
    await rule('2026-11-30T00:00:00Z');
    final before = open();
    await before.read(aiProviderStateProvider.future);
    before.read(folderRuleWorkProvider);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(wire.asked, 0, reason: 'older than the rule');
    before.dispose();
    await rule('2026-11-01T00:00:00Z', cap: 1);
    final capped = open();
    await capped.read(aiProviderStateProvider.future);
    capped.read(folderRuleWorkProvider);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(wire.asked, 0, reason: 'a clip costs more than the cap');
  });

  test('**the guard**: "stop all AI" holds a batch, and it goes on when AI '
      'is let back', () async {
    final c = open();
    await c.read(aiProviderStateProvider.future);
    final jobs = c.read(batchJobsProvider.notifier);
    final plan = (await jobs.plan(BatchTask.summary, clips, where: courses))!;
    await c.read(aiOffProvider.notifier).set(true);
    await jobs.start(plan);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(wire.asked, 0);
    await c.read(aiOffProvider.notifier).set(false);
    await settle(c, () {
      final v = c.read(batchJobsProvider).views;
      return v.isNotEmpty && v.single.counts.finished;
    });
    expect(c.read(batchJobsProvider).views.single.counts.done, 2);
  });
}
