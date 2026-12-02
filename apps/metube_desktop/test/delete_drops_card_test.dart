import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/auto_tags_data.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/speech/speech_queue.dart';
import 'package:metube_desktop/data/speech/speech_task.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/features/clip/clip_actions.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'support/shell_harness.dart';
import 'support/temp_dir.dart';

/// No summary is kept for a clip that is gone: a card left behind would be
/// shown to a linked assistant, and counted as made.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_drop_card'));
  tearDown(() => removeTempDir(dir));

  testWidgets('**the guard**: deleting a clip deletes its summary', (
    tester,
  ) async {
    const url = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';
    const other = 'https://www.youtube.com/watch?v=bbbbbbbbbbb';
    final store = ArtifactStore(Directory('${dir.path}/results'));
    final h = ShellHarness(
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [aiArtifactStoreProvider.overrideWithValue(store)],
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EmberSidebar)),
    );
    await tester.runAsync(() async {
      for (final u in [url, other]) {
        await store.write(
          Artifact(
            id: ArtifactId(ClipCard.kind, u, 'en'),
            model: 'm',
            createdAt: DateTime(2026, 11, 22),
            data: const {'summary': 'A clip.'},
          ),
        );
      }
      await container.read(clipActionsProvider).deleteFromServer(url);
    });
    expect(await tester.runAsync(() => store.readFor(url)), isEmpty);
    expect(await tester.runAsync(() => store.readFor(other)), hasLength(1));
  });

  testWidgets('**the guard**: deleting a clip takes its automatic tags off '
      'it, so the tag list counts only clips that exist', (tester) async {
    const url = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';
    const other = 'https://www.youtube.com/watch?v=bbbbbbbbbbb';
    final h = ShellHarness(server: ServerConfig(baseUrl: 'http://nas:8081'));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EmberSidebar)),
    );
    final tags = container.read(autoTagStoreProvider);
    await tester.runAsync(() async {
      await tags.addWords([
        const AutoTagWord(id: 'w:cooking', name: 'cooking'),
      ]);
      for (final u in [url, other]) {
        await tags.put(u, [
          const AutoTag(id: 'w:cooking', confidence: 0.9),
        ], from: AutoTagBasis.title);
      }
      await container.read(clipActionsProvider).deleteFromServer(url);
    });
    final view = await tester.runAsync(tags.read);
    expect(view!.counts()['w:cooking'], 1);
    expect(view.urlsWith('w:cooking'), [other]);
  });

  testWidgets('**the guard**: deleting a clip deletes its transcripts, '
      'marked so the sync takes them off the other devices too', (
    tester,
  ) async {
    const url = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';
    const other = 'https://www.youtube.com/watch?v=bbbbbbbbbbb';
    final store = TranscriptStore(Directory('${dir.path}/transcripts'));
    final h = ShellHarness(
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [transcriptStoreProvider.overrideWithValue(store)],
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EmberSidebar)),
    );
    Transcript talk(String u, String language) => Transcript(
      canonicalUrl: u,
      language: language,
      source: 'captions',
      fetchedAt: DateTime(2026, 11, 20),
      segments: const [
        TranscriptSegment(
          start: Duration.zero,
          end: Duration(seconds: 2),
          text: 'Hello',
        ),
      ],
    );
    await tester.runAsync(() async {
      await store.write(talk(url, 'en'));
      await store.write(talk(url, 'ar'));
      await store.write(talk(other, 'en'));
      await container.read(clipActionsProvider).deleteFromServer(url);
    });
    expect(await tester.runAsync(() => store.readFor(url)), isEmpty);
    expect(await tester.runAsync(() => store.readFor(other)), hasLength(1));
    final gone = await tester.runAsync(
      () => container.read(transcriptsGoneProvider).since(),
    );
    expect(gone!.keys, {
      TranscriptStore.nameFor(url, 'en'),
      TranscriptStore.nameFor(url, 'ar'),
    });
  });

  testWidgets('**the guard**: deleting a clip takes it off the transcription '
      'queue, so no text is written for a clip that is gone', (tester) async {
    const url = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';
    const other = 'https://www.youtube.com/watch?v=bbbbbbbbbbb';
    final h = ShellHarness(
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        // Paused, so both wait where the test can see them.
        initialSpeechQueueProvider.overrideWithValue(
          const SpeechQueueState(
            paused: true,
            tasks: [
              SpeechTask(canonicalUrl: url, title: 'A'),
              SpeechTask(canonicalUrl: other, title: 'B'),
            ],
          ),
        ),
      ],
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EmberSidebar)),
    );
    await tester.runAsync(
      () => container.read(clipActionsProvider).deleteFromServer(url),
    );
    final left = container.read(speechQueueProvider).tasks;
    expect(left.map((t) => t.canonicalUrl), [other]);
  });
}
