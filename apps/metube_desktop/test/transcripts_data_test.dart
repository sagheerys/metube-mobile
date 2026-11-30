import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'support/temp_dir.dart';

void main() {
  late Directory dir;
  late TranscriptStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_transcripts_');
    store = TranscriptStore(dir);
  });
  tearDown(() => removeTempDir(dir));

  Transcript said(String language) => Transcript(
    canonicalUrl: 'https://youtu.be/aaaaaaaaaaa',
    language: language,
    source: 'sidecar',
    fetchedAt: DateTime(2026, 10, 24),
    segments: [
      TranscriptSegment(
        start: Duration.zero,
        end: const Duration(seconds: 3),
        text: 'said in $language',
      ),
    ],
  );

  Future<Transcript?> read(TranscriptStore? on) {
    final container = ProviderContainer(
      overrides: [transcriptStoreProvider.overrideWithValue(on)],
    );
    addTearDown(container.dispose);
    return container.read(
      transcriptForProvider((
        canonicalUrl: 'https://youtu.be/aaaaaaaaaaa',
        serverFilename: null,
      )).future,
    );
  }

  test('a transcript kept on this computer is read from there', () async {
    await store.write(said('en'));
    expect((await read(store))!.segments.single.text, 'said in en');
  });

  // Owner's decision 2026-11-04: the reader's language, then English, and
  // nothing else. The first one kept used to stand in.
  test('**the guard**: only another language kept is not shown', () async {
    await store.write(said('ar'));
    await store.write(said('es'));
    expect(await read(store), isNull);
  });

  test("with several, the reader's language wins over the rest", () async {
    // The test machine reads English.
    await store.write(said('de'));
    await store.write(said('en'));
    expect((await read(store))!.language, 'en');
  });

  test('none kept and no server: no transcript, no error', () async {
    expect(await read(store), isNull);
    expect(await read(null), isNull);
  });

  group("the server's file, when the clip opens", () {
    const url = 'https://youtu.be/aaaaaaaaaaa';
    late _Server server;
    late ProviderContainer c;

    setUp(() {
      server = _Server();
      c = ProviderContainer(
        overrides: [
          transcriptStoreProvider.overrideWithValue(store),
          apiClientProvider.overrideWithValue(server),
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        ],
      );
      addTearDown(c.dispose);
    });

    Future<Transcript?> open() => c.read(
      transcriptForProvider((canonicalUrl: url, serverFilename: 'a.mp4'))
          .future,
    );

    test('is read and kept when nothing was deleted', () async {
      expect((await open())!.segments.single.text, 'the elephants');
      expect(server.asked, isNotEmpty);
    });

    test('**the guard**: a transcript the user deleted is not read back '
        'from it by itself', () async {
      await c.read(transcriptsGoneProvider).mark([
        for (final language in ['en', 'ar'])
          TranscriptStore.nameFor(url, language),
      ]);
      expect(await open(), isNull);
      expect(server.asked, isEmpty);
    });
  });
}

/// The server's files: one subtitles file beside every clip.
class _Server implements MeTubeApiClient {
  final asked = <String>[];

  @override
  Future<String> fetchText(String serverFilename, {int maxBytes = 0}) async {
    asked.add(serverFilename);
    return 'WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nthe elephants\n';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
