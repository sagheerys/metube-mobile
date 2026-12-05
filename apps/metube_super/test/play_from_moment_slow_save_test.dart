import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/course_data.dart';
import 'package:metube_super/features/ai/course_parts.dart';
import 'package:metube_super/features/player/playback_providers.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show PlaybackPositionStore;
import 'package:mt_ui/mt_ui.dart';

/// A store whose writes take as long as [delay]: a busy phone, or another
/// write holding the lock.
class _SlowStore extends MemoryKeyValueStore {
  Duration delay = Duration.zero;

  Future<void> _wait() async {
    // No timer at all when not slowed: the fake clock only moves when
    // pumped.
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  @override
  Future<void> setInt(String key, int value) async {
    await _wait();
    return super.setInt(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _wait();
    return super.remove(key);
  }
}

/// **A lesson played from the course closes the course page first**, then
/// saves where to start and opens the player. The page's own context was
/// used to open it, so a save slower than the closing animation found it
/// gone and the player never came: the tap did nothing at all.
void main() {
  testWidgets('a lesson opens the player even when saving its moment '
      'outlasts the closing page', (tester) async {
    final kv = _SlowStore();
    const lesson = LibraryItem(
      canonicalUrl: 'https://v/lesson1',
      title: 'Lesson one',
      onServer: true,
      serverFilename: 'Course/lesson1.mp4',
      duration: Duration(minutes: 20),
    );
    const view = CourseView(
      name: 'Home lab course',
      key: 'list:1',
      lessons: [],
      items: [lesson],
      private: {},
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/course'),
              child: const Text('course'),
            ),
          ),
        ),
        GoRoute(
          path: '/course',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  playLesson(context, view, 1, const Duration(minutes: 3)),
              child: const Text('lesson'),
            ),
          ),
        ),
        GoRoute(
          path: '/player',
          builder: (_, _) => const Scaffold(body: Text('player')),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        playbackPositionsProvider.overrideWithValue(
          PlaybackPositionStore(store: kv, mutex: PrefsMutex()),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          locale: const Locale('en'),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('course'));
    await tester.pumpAndSettle();

    kv.delay = const Duration(seconds: 5);
    await tester.tap(find.text('lesson'));
    // The course page is closed and gone while the moment is being saved.
    await tester.pumpAndSettle();
    expect(find.text('lesson'), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(find.text('player'), findsOneWidget);
    expect(
      container.read(playbackRequestProvider)?.items.single.canonicalUrl,
      lesson.canonicalUrl,
    );
  });
}
