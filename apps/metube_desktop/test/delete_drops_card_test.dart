import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/features/clip/clip_actions.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import 'support/shell_harness.dart';

/// No summary is kept for a clip that is gone: a card left behind would be
/// shown to a linked assistant, and counted as made.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_drop_card'));
  tearDown(() => dir.deleteSync(recursive: true));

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
}
