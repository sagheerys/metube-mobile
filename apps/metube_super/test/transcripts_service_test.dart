import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

/// **Searching inside clips, the Super side** (2026-09-30): the transcript
/// is fetched before each YouTube clip is added, kept on the phone, and
/// never shown in the library as a clip of its own.
void main() {
  const id = 'jNQXAC9IVRw';
  const watch = 'https://www.youtube.com/watch?v=$id';

  late Directory temp;
  late _FakeServer server;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('mtf_transcripts_super');
    server = _FakeServer()
      ..texts['Me at the zoo [$id].ar.srt'] =
          '1\n00:00:01,000 --> 00:00:02,000\nhere we are\n'
      ..texts['Me at the zoo [$id].en.srt'] =
          '1\n00:00:01,000 --> 00:00:02,000\nthe elephants\n';
  });
  // The log is written without waiting, and Windows will not delete a file
  // still open: the folder is retried for a moment rather than failing a
  // test that passed (the cause of this file's occasional failures).
  tearDown(() async {
    for (var tries = 0; ; tries++) {
      try {
        temp.deleteSync(recursive: true);
        return;
      } on FileSystemException {
        if (tries == 40) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
  });

  Future<ProviderContainer> container({
    bool enabled = true,
    String localeCode = 'ar',
    ArtifactStore? artifacts,
  }) async {
    final c = ProviderContainer(
      overrides: [
        if (artifacts != null)
          aiArtifactStoreProvider.overrideWithValue(artifacts),
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(
          SuperSettings(localeCode: localeCode),
        ),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${temp.path}/log.txt'),
        ),
        transcriptsRootProvider.overrideWith(
          (ref) async => Directory('${temp.path}/transcripts'),
        ),
        captionsFetcherFactoryProvider.overrideWithValue(
          (api) => CaptionsFetcher(api, wait: (_) async {}),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(transcriptsEnabledProvider.future);
    if (enabled) await c.read(transcriptsEnabledProvider.notifier).set(true);
    return c;
  }

  DownloadTask task(String url, {bool batch = false}) =>
      DownloadTask(inputUrl: url, quality: Quality.best, isBatchMember: batch);

  test('off by default: the server is not even asked', () async {
    final c = await container(enabled: false);
    await c
        .read(transcriptsServiceProvider)
        .fetchBeforeAdd(task(watch), server);

    expect(server.historyReads, 0);
    expect(Directory('${temp.path}/transcripts').existsSync(), isFalse);
  });

  test('on: a YouTube clip has its transcript kept and searchable', () async {
    final c = await container();
    await c
        .read(transcriptsServiceProvider)
        .fetchBeforeAdd(task('https://youtu.be/$id'), server);

    expect(server.captionsAsked, [
      '$watch ar',
      '$watch en',
    ], reason: 'the app language first, then English');
    final store = await c.read(transcriptStoreProvider.future);
    expect(
      (await store.read(watch, 'ar'))!.segments.single.text,
      'here we are',
    );
    expect(
      (await store.read(watch, 'en'))!.segments.single.text,
      'the elephants',
    );
    expect(server.historyReads, greaterThan(0));
    final index = await c.read(transcriptIndexProvider.future);
    expect(index.search('here we').single.canonicalUrl, watch);
    expect((await c.read(transcriptStatsProvider.future)).clips, 1);
  });

  test('in English, English alone: a second language adds nothing', () async {
    final c = await container(localeCode: 'en');
    await c
        .read(transcriptsServiceProvider)
        .fetchBeforeAdd(task('https://youtu.be/$id'), server);

    expect(server.captionsAsked, ['$watch en']);
    final store = await c.read(transcriptStoreProvider.future);
    expect(await store.read(watch, 'ar'), isNull);
    expect(
      (await store.read(watch, 'en'))!.segments.single.text,
      'the elephants',
    );
  });

  // Owner's decision 2026-11-04, replacing the request of 2026-10-15: a
  // reader of English gets English alone, even for a clip spoken in Spanish
  // whose own Spanish is right there on the server.
  test('**the guard**: in English, a clip spoken in Spanish keeps English '
      'alone', () async {
    server.texts['Me at the zoo [$id].es-orig.srt'] =
        '1\n00:00:01,000 --> 00:00:02,000\nlos elefantes\n';
    final c = await container(localeCode: 'en');
    await c
        .read(transcriptsServiceProvider)
        .fetchBeforeAdd(task('https://youtu.be/$id'), server);

    expect(server.captionsAsked, ['$watch en']);
    final store = await c.read(transcriptStoreProvider.future);
    expect(await store.read(watch, 'es'), isNull);
  });

  test('in Arabic, Arabic and English whatever is spoken', () async {
    final c = await container();
    await c
        .read(transcriptsServiceProvider)
        .fetchBeforeAdd(task('https://youtu.be/$id'), server);

    expect(server.captionsAsked, ['$watch ar', '$watch en']);
  });

  test('playlists, their members and other sites are left alone', () async {
    final c = await container();
    final service = c.read(transcriptsServiceProvider);
    await service.fetchBeforeAdd(task(watch, batch: true), server);
    await service.fetchBeforeAdd(
      task(
        'https://www.youtube.com/playlist?list=PL590L5WQmH8fJ54F369BLDSqIwcs-TCfs',
      ),
      server,
    );
    await service.fetchBeforeAdd(task('https://vimeo.com/76979871'), server);

    expect(server.historyReads, 0);
  });

  test('while off, transcripts on disk are not even read', () async {
    final c = await container(enabled: false);
    await TranscriptStore(Directory('${temp.path}/transcripts')).write(
      Transcript(
        canonicalUrl: watch,
        language: 'ar',
        source: 'captions',
        fetchedAt: DateTime.utc(2026),
        segments: const [
          TranscriptSegment(
            start: Duration.zero,
            end: Duration(seconds: 1),
            text: 'x',
          ),
        ],
      ),
    );
    expect((await c.read(transcriptIndexProvider.future)).length, 0);
  });

  test('export, delete, import: nothing lost', () async {
    final c = await container();
    final service = c.read(transcriptsServiceProvider);
    await service.fetchBeforeAdd(task(watch), server);
    final exported = await service.exportAll();

    await service.deleteAll();
    expect((await c.read(transcriptIndexProvider.future)).length, 0);
    expect(Directory('${temp.path}/transcripts').existsSync(), isFalse);

    expect(await service.importAll(exported), 2, reason: 'both languages');
    expect(
      (await c.read(transcriptIndexProvider.future))
          .search('here')
          .single
          .canonicalUrl,
      watch,
    );
    expect(await service.importAll('{"app": "MTF", "prefs": {}}'), isNull);
  });

  test('**the guard**: the export carries the summaries, and an import on '
      'a new phone restores them', () async {
    final card = Artifact(
      id: ArtifactId(ClipCard.kind, watch, 'en'),
      model: 'deepseek-chat',
      createdAt: DateTime.utc(2026, 11, 30),
      data: const ClipCard(
        summary: 'A walk past the elephants.',
        basis: CardBasis(source: 'youtube', language: 'en'),
      ).toJson(),
    );
    final old = ArtifactStore(Directory('${temp.path}/old_results'));
    await old.write(card);
    final c = await container(artifacts: old);
    final service = c.read(transcriptsServiceProvider);
    await service.fetchBeforeAdd(task(watch), server);
    final exported = await service.exportAll();

    final fresh = ArtifactStore(Directory('${temp.path}/new_results'));
    final d = await container(artifacts: fresh);
    expect(await d.read(transcriptsServiceProvider).importAll(exported), 2);
    final back = await fresh.read(card.id);
    expect(back!.data['summary'], 'A walk past the elephants.');
  });

  test('the history the screens read never holds a subtitles job', () async {
    final api = MeTubeApiClient(
      config: ServerConfig(baseUrl: 'https://srv.example.com'),
      dio: Dio()
        ..httpClientAdapter = _HistoryAdapter({
          'done': [
            {'url': watch, 'download_type': 'video', 'status': 'finished'},
            {'url': watch, 'download_type': 'captions', 'status': 'finished'},
          ],
          'queue': [],
        }),
    );
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(const SuperSettings()),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${temp.path}/log.txt'),
        ),
        apiClientProvider.overrideWithValue(api),
      ],
    );
    addTearDown(c.dispose);

    final history = await c.read(historyProvider.future);
    expect(history!.done.map((i) => i.downloadType), ['video']);
  });

  test("transcripts stay out of Google's cloud backup", () {
    // Its ceiling is 25MB for the whole app: passing it stops the backup
    // of every setting, silently.
    final legacy = File('android/app/src/main/res/xml/backup_rules.xml')
        .readAsStringSync();
    final modern = File(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    ).readAsStringSync();
    final cloud = modern.substring(
      modern.indexOf('<cloud-backup>'),
      modern.indexOf('</cloud-backup>'),
    );
    // The AI results and their ledger, under the same ceiling.
    for (final folder in ['transcripts/', 'ai/']) {
      final rule = '<exclude domain="file" path="$folder"/>';
      expect(legacy, contains(rule), reason: folder);
      expect(cloud, contains(rule), reason: folder);
    }
  });

  test('**the guard**: "delete every transcript" marks each for the other '
      'devices; "stop and delete" empties this phone alone', () async {
    final c = await container();
    final service = c.read(transcriptsServiceProvider);
    await service.fetchBeforeAdd(task(watch), server);
    await service.deleteAll();
    expect(await c.read(transcriptsGoneProvider).since(), isEmpty);
    await service.fetchBeforeAdd(task(watch), server);
    await service.deleteAll(everywhere: true);
    expect((await c.read(transcriptsGoneProvider).since()).keys, {
      TranscriptStore.nameFor(watch, 'ar'),
      TranscriptStore.nameFor(watch, 'en'),
    });
  });

  test('**the guard**: an exported file taken back beats the deletion, or '
      'the next sync would take it away again', () async {
    final c = await container();
    final service = c.read(transcriptsServiceProvider);
    await service.fetchBeforeAdd(task(watch), server);
    final exported = TranscriptBundle.encode(
      await (await c.read(transcriptStoreProvider.future)).readFor(watch),
    );
    await service.deleteAll(everywhere: true);
    await service.importAll(exported);
    expect(await c.read(transcriptsGoneProvider).since(), isEmpty);
  });
}

/// A MeTube server that answers subtitles jobs at once: each finishes as a
/// `done` entry named for its language, and is gone once deleted.
class _FakeServer implements MeTubeApi {
  int historyReads = 0;
  final captionsAsked = <String>[];
  final texts = <String, String>{};
  final _done = <Map<String, Object>>[];

  @override
  Future<HistoryResponse> fetchHistory() async {
    historyReads++;
    return HistoryResponse.fromJson({'done': _done, 'queue': []});
  }

  @override
  Future<void> addCaptions(String url, {required String language}) async {
    captionsAsked.add('$url $language');
    _done.add({
      'url': url,
      'download_type': 'captions',
      'status': 'finished',
      'filename': 'Me at the zoo [jNQXAC9IVRw].$language.srt',
    });
  }

  @override
  Future<String> fetchText(String serverFilename, {int maxBytes = 0}) async =>
      texts[serverFilename] ?? (throw const NoApiException());

  @override
  Future<void> delete(
    List<String> canonicalUrls, {
    String where = 'done',
  }) async => _done.removeWhere((e) => canonicalUrls.contains(e['url']));

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _HistoryAdapter implements HttpClientAdapter {
  _HistoryAdapter(this.body);

  final Map<String, Object> body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  @override
  void close({bool force = false}) {}
}
