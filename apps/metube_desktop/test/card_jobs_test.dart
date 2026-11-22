import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

const _url = 'https://www.youtube.com/watch?v=backups0000';

final _text = Transcript(
  canonicalUrl: _url,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 20),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 20),
      text: 'One disk means one point of failure.',
    ),
  ],
);

const _clip = CardClip(
  canonicalUrl: _url,
  title: 'Home Lab Hour',
  duration: Duration(minutes: 2),
);

final _reply = AiHttpResponse(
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

/// Holds its answer until the test lets it go, like a provider that takes
/// its time; [honoursCancel] off, it answers even after a cancel.
final class _Slow implements AiTransport {
  _Slow({this.honoursCancel = true});

  final bool honoursCancel;
  final arrived = Completer<void>();
  final release = Completer<void>();

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    arrived.complete();
    await Future.any([
      release.future,
      if (honoursCancel && cancel != null) cancel.whenCancelled,
    ]);
    if (honoursCancel && (cancel?.isCancelled ?? false)) {
      throw AiFailure(AiFailureKind.cancelled, sent: true);
    }
    return _reply;
  }
}

/// A summary being made stops when a privacy switch says so, saying why,
/// and none is kept for a clip deleted while it was being made.
void main() {
  late Directory dir;
  late ArtifactStore store;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('card_jobs');
    store = ArtifactStore(Directory('${dir.path}${Platform.pathSeparator}r'));
  });
  // The log line is written after the job ends; the folder goes once it
  // is let go.
  tearDown(() async {
    for (var i = 0; i < 50; i++) {
      try {
        return dir.deleteSync(recursive: true);
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }
  });

  Future<ProviderContainer> ready(_Slow transport) async {
    final kv = MemoryKeyValueStore();
    final secrets = MemorySecretStore();
    await AiProviderStore(
      store: kv,
      secrets: secrets,
      mutex: PrefsMutex(),
      prefix: 'ember_',
    ).save(
      AiProviderSettings(
        templateId: 'deepseek',
        address: AiTemplates.deepSeek.address,
        addedAt: DateTime(2026, 11, 20),
        models: const {AiTask.summary: 'deepseek-flash'},
      ),
      key: AiSecret('sk-test0000aaaa1111bbbb2222'),
    );
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(kv),
        secretStoreProvider.overrideWithValue(secrets),
        aiTransportProvider.overrideWithValue((_) => transport),
        aiArtifactStoreProvider.overrideWithValue(store),
        cardLanguageProvider.overrideWithValue('en'),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${dir.path}${Platform.pathSeparator}log.txt'),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(cardJobsProvider, (_, _) {});
    await c.read(aiProviderStateProvider.future);
    return c;
  }

  Future<(Future<void>, CardJobs)> running(
    ProviderContainer c,
    _Slow transport,
  ) async {
    final jobs = c.read(cardJobsProvider.notifier);
    final run = jobs.start(_clip, _text);
    await transport.arrived.future;
    expect(c.read(cardJobsProvider)[_url]?.busy, isTrue);
    return (run, jobs);
  }

  test('**the guard**: "stop all AI" stops the summary now, and it says '
      'so', () async {
    final t = _Slow();
    final c = await ready(t);
    final (run, _) = await running(c, t);
    await c.read(aiOffProvider.notifier).set(true);
    await run;
    final failure = c.read(cardJobsProvider)[_url]?.failure;
    expect(failure?.kind, AiFailureKind.blockedBySetting);
    expect(failure?.blockedBy, AiBlockedBy.aiOff);
    expect(await store.readFor(_url), isEmpty);
  });

  test('**the guard**: "local only" turned on stops a summary at a '
      'provider on the internet', () async {
    final t = _Slow();
    final c = await ready(t);
    final (run, _) = await running(c, t);
    await c
        .read(aiProviderStateProvider.notifier)
        .change((s) => s.copyWith(localOnly: true));
    await run;
    final failure = c.read(cardJobsProvider)[_url]?.failure;
    expect(failure?.blockedBy, AiBlockedBy.localOnly);
    expect(await store.readFor(_url), isEmpty);
  });

  test('**the guard**: a clip deleted while its answer is on the way keeps '
      'no card, and shows no job', () async {
    final t = _Slow(honoursCancel: false);
    final c = await ready(t);
    final (run, jobs) = await running(c, t);
    jobs.forget(_url);
    t.release.complete();
    await run;
    expect(c.read(cardJobsProvider)[_url], isNull);
    expect(await store.readFor(_url), isEmpty);
  });

  test('left alone, the card is made and kept', () async {
    final t = _Slow();
    final c = await ready(t);
    final (run, _) = await running(c, t);
    t.release.complete();
    await run;
    expect(c.read(cardJobsProvider)[_url], isNull);
    expect(await store.readFor(_url), hasLength(1));
  });
}
