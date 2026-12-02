import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/auto_tags_data.dart';
import 'package:metube_super/features/ai/hear_jobs.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/library/library_actions.dart';
import 'package:metube_super/features/screen/screen_data.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart'
    show MTMediaRemover, MediaDeleteRefusedException;
import 'package:mt_transcripts/mt_transcripts.dart';

/// **Found by reading the code 2026-09-19**, while auditing what deleting
/// on the server touches.
///
/// The library has a documented state for "local and no longer on the
/// server" ([LibraryItem.fromOfflineOnly]) — and deleting from the server
/// made that state unreachable: pruning removed the offline entry along
/// with everything else, so the copy on the phone vanished from the
/// library **while its file stayed on disk**, invisible and unreclaimable.
/// The clip is still playable; its tags, position and cover belong to it.
/// A hearing under way for every clip; what deleting stops is recorded.
class _Hearing extends HearJobs {
  final forgotten = <String>[];

  @override
  Map<String, HearJob> build() => const {};

  @override
  void forget(String url) => forgotten.add(url);
}

void main() {
  // The copy Android refuses is asked for over a platform channel.
  TestWidgetsFlutterBinding.ensureInitialized();
  const onServer = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';
  const alsoLocal = 'https://www.youtube.com/watch?v=bbbbbbbbbbb';

  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('mtf_prune'));
  tearDown(() => temp.deleteSync(recursive: true));

  ProviderContainer container({
    ArtifactStore? results,
    HearJobs? hearing,
    ScreenTextStore? screen,
    MTMediaRemover? remover,
  }) {
    final c = ProviderContainer(
      overrides: [
        if (remover != null) mediaRemoverProvider.overrideWithValue(remover),
        if (screen != null) screenStoreProvider.overrideWithValue(screen),
        if (hearing != null) hearJobsProvider.overrideWith(() => hearing),
        aiArtifactStoreProvider.overrideWithValue(results),
        transcriptsRootProvider.overrideWith(
          (ref) async => Directory('${temp.path}/transcripts'),
        ),
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(const SuperSettings()),
        // Every index write asks for an automatic backup, which wants the
        // diagnostic log and a media folder that only `main` provides.
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_test.log'),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// A real file, because the fix checks the disk rather than trusting the
  /// index.
  String saveFile(String name) {
    final file = File('${temp.path}${Platform.pathSeparator}$name')
      ..writeAsBytesSync(const [0]);
    return file.path;
  }

  Future<void> tagIt(ProviderContainer c, String url) =>
      c.read(tagsIndexProvider).put(url, const ['وثائقي']);

  group('deleting on the server keeps what is on the phone', () {
    test('an item with a local copy keeps its entry and its tags', () async {
      final c = container();
      final path = saveFile('kept.mp4');
      await c.read(offlineIndexProvider).put(alsoLocal, path);
      await tagIt(c, alsoLocal);
      await c
          .read(playbackPositionsProvider)
          .save(alsoLocal, const Duration(minutes: 3));

      await c.read(libraryActionsProvider).pruneItemData([alsoLocal]);

      expect(
        (await c.read(offlineIndexProvider).readAll())[alsoLocal],
        path,
        reason: 'the copy on the phone used to disappear with the server row',
      );
      expect(await c.read(tagsIndexProvider).tagsOf(alsoLocal), ['وثائقي']);
      expect(
        await c.read(playbackPositionsProvider).positionOf(alsoLocal),
        const Duration(minutes: 3),
      );
      expect(File(path).existsSync(), isTrue);
    });

    test('**the guard**: a deleted clip stops its hearing, so no text is '
        'written for a clip that is gone; a kept copy goes on', () async {
      final hearing = _Hearing();
      final c = container(hearing: hearing);
      c.read(hearJobsProvider);
      await c.read(offlineIndexProvider).put(alsoLocal, saveFile('kept.mp4'));
      await c.read(libraryActionsProvider).pruneItemData([onServer, alsoLocal]);
      expect(hearing.forgotten, [onServer]);
    });

    test('an item with no local copy is still pruned whole', () async {
      final c = container();
      await tagIt(c, onServer);

      await c.read(libraryActionsProvider).pruneItemData([onServer]);

      expect(await c.read(tagsIndexProvider).tagsOf(onServer), isEmpty);
    });

    test(
      'an index entry whose file is gone is a corpse like any other',
      () async {
        final c = container();
        await c
            .read(offlineIndexProvider)
            .put(alsoLocal, '${temp.path}/deleted-from-outside.mp4');
        await tagIt(c, alsoLocal);

        await c.read(libraryActionsProvider).pruneItemData([alsoLocal]);

        expect(await c.read(offlineIndexProvider).readAll(), isEmpty);
        expect(await c.read(tagsIndexProvider).tagsOf(alsoLocal), isEmpty);
      },
    );

    test('deleting the local-only item for good takes its data with '
        'it', () async {
      // The prune above keeps a local copy's tags and position on purpose,
      // so the day the copy itself is deleted they must go with it — or a
      // dead entry stays in every index and playlist (the 2026-09-04
      // defect), now for every clip that was ever deleted on the server.
      final c = container();
      final path = saveFile('local-only.mp4');
      await c.read(offlineIndexProvider).put(alsoLocal, path);
      await tagIt(c, alsoLocal);
      await c
          .read(playbackPositionsProvider)
          .save(alsoLocal, const Duration(minutes: 3));

      await c
          .read(libraryActionsProvider)
          .deleteLocalOnly(
            LibraryItem(
              canonicalUrl: alsoLocal,
              title: 'local only',
              localPath: path,
            ),
          );

      expect(File(path).existsSync(), isFalse);
      expect(await c.read(offlineIndexProvider).readAll(), isEmpty);
      expect(await c.read(tagsIndexProvider).tagsOf(alsoLocal), isEmpty);
      expect(
        await c.read(playbackPositionsProvider).positionOf(alsoLocal),
        isNull,
      );
    });

    test('a mixed batch prunes one and keeps the other', () async {
      final c = container();
      final path = saveFile('kept.mp4');
      await c.read(offlineIndexProvider).put(alsoLocal, path);
      await tagIt(c, alsoLocal);
      await tagIt(c, onServer);

      await c.read(libraryActionsProvider).pruneItemData([onServer, alsoLocal]);

      expect(await c.read(tagsIndexProvider).tagsOf(onServer), isEmpty);
      expect(await c.read(tagsIndexProvider).tagsOf(alsoLocal), ['وثائقي']);
      expect((await c.read(offlineIndexProvider).readAll())[alsoLocal], path);
    });

    test('**the guard**: a deleted clip takes its summary with it; a clip '
        'still on the phone keeps its own', () async {
      final results = ArtifactStore(Directory('${temp.path}/results'));
      final c = container(results: results);
      final path = saveFile('kept.mp4');
      await c.read(offlineIndexProvider).put(alsoLocal, path);
      for (final u in [onServer, alsoLocal]) {
        await results.write(
          Artifact(
            id: ArtifactId(ClipCard.kind, u, 'en'),
            model: 'm',
            createdAt: DateTime(2026, 11, 22),
            data: const {'summary': 'A clip.'},
          ),
        );
      }

      await c.read(libraryActionsProvider).pruneItemData([onServer, alsoLocal]);

      expect(await results.readFor(onServer), isEmpty);
      expect(await results.readFor(alsoLocal), hasLength(1));
    });

    test('**the guard**: a deleted clip takes its transcripts with it, '
        'marked for the other devices; a clip still on the phone keeps its '
        'own', () async {
      final c = container();
      final path = saveFile('kept.mp4');
      await c.read(offlineIndexProvider).put(alsoLocal, path);
      final store = await c.read(transcriptStoreProvider.future);
      for (final u in [onServer, alsoLocal]) {
        await store.write(
          Transcript(
            canonicalUrl: u,
            language: 'en',
            source: 'captions',
            fetchedAt: DateTime(2026, 11, 20),
            segments: const [
              TranscriptSegment(
                start: Duration.zero,
                end: Duration(seconds: 2),
                text: 'Hello',
              ),
            ],
          ),
        );
      }

      await c.read(libraryActionsProvider).pruneItemData([onServer, alsoLocal]);

      expect(await store.readFor(onServer), isEmpty);
      expect(await store.readFor(alsoLocal), hasLength(1));
      expect((await c.read(transcriptsGoneProvider).since()).keys, {
        TranscriptStore.nameFor(onServer, 'en'),
      });
    });

    test(
      '**the guard**: a deleted clip takes its automatic tags and its '
      'screen text with it; a clip still on the phone keeps its own',
      () async {
        final screen = ScreenTextStore(Directory('${temp.path}/screen'));
        final c = container(screen: screen);
        final path = saveFile('kept.mp4');
        await c.read(offlineIndexProvider).put(alsoLocal, path);
        final tags = c.read(autoTagStoreProvider);
        await tags.addWords([
          const AutoTagWord(id: 'w:cooking', name: 'cooking'),
        ]);
        for (final u in [onServer, alsoLocal]) {
          await tags.put(u, [
            const AutoTag(id: 'w:cooking', confidence: 0.9),
          ], from: AutoTagBasis.title);
          await screen.write(
            ScreenText(
              canonicalUrl: u,
              readAt: DateTime(2026, 12, 2),
              lines: const [ScreenLine(Duration.zero, 'github.com/x/y')],
            ),
          );
        }

        await c.read(libraryActionsProvider).pruneItemData([
          onServer,
          alsoLocal,
        ]);

        final view = await tags.read();
        expect(view.counts()['w:cooking'], 1);
        expect(view.urlsWith('w:cooking'), [alsoLocal]);
        expect(await screen.read(onServer), isNull);
        expect(await screen.read(alsoLocal), isNotNull);
      },
    );

    test(
      '**the guard**: a copy Android no longer counts as the app own, '
      'kept in its dialog, stays listed as on the phone and says so',
      () async {
        final path = saveFile('earlier_install.mp4');
        final c = container(
          remover: MTMediaRemover(
            deleteFile: (_) async =>
                throw const FileSystemException('No such file or directory'),
          ),
        );
        await c.read(offlineIndexProvider).put(alsoLocal, path);
        final item = LibraryItem(
          canonicalUrl: alsoLocal,
          title: 'Kept',
          localPath: path,
          onServer: true,
        );
        await expectLater(
          c.read(libraryActionsProvider).removeLocalCopy(item),
          throwsA(isA<MediaDeleteRefusedException>()),
        );
        expect(File(path).existsSync(), isTrue);
        expect((await c.read(offlineIndexProvider).readAll())[alsoLocal], path);
      },
    );
  });
}
