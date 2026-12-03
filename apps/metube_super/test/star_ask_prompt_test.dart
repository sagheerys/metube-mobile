import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/star/star_ask_prompt.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

/// The star question on the phone: a sheet over the library after the
/// third download of this app that the server completed, and over nothing
/// else.
void main() {
  final l = lookupMTLocalizations(const Locale('en'));

  late MemoryKeyValueStore store;
  late List<String> opened;
  late StreamController<List<DownloadTask>> engine;
  late List<DownloadTask> tasks;
  late ProviderContainer container;
  late GoRouter router;

  StarAsk ask() => StarAsk(store: store, mutex: PrefsMutex());

  setUp(() {
    MTRouteDepth.depth.value = 0;
    store = MemoryKeyValueStore();
    opened = [];
    tasks = [];
    engine = StreamController<List<DownloadTask>>();
    container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(store),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        // The prompt notes in the log when it opens.
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_test.log'),
        ),
        starPageOpenerProvider.overrideWithValue(
          (url) async => opened.add(url),
        ),
        engineTasksProvider.overrideWith((ref) => engine.stream),
      ],
    );
    router = GoRouter(
      observers: [MTRouteDepth.instance],
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => Scaffold(body: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const StarAskPrompt(
                    child: Scaffold(body: Text('library')),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/settings',
                  builder: (_, _) => const Scaffold(body: Text('settings')),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/player',
          builder: (_, _) => const Scaffold(body: Text('player')),
        ),
      ],
    );
  });

  tearDown(() {
    router.dispose();
    container.dispose();
    // Not awaited: with no listener left, a closed stream never says done.
    unawaited(engine.close());
  });

  Widget app({
    Brightness brightness = Brightness.light,
    ProviderContainer? scope,
  }) => UncontrolledProviderScope(
    container: scope ?? container,
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('en'),
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      theme: mtTheme(MTVariant.superApp, brightness),
    ),
  );

  /// One download through the engine as Super runs it: added, fetched by
  /// the server, then completed.
  Future<void> finishOne(WidgetTester tester) async {
    final task = DownloadTask(
      inputUrl: 'https://youtu.be/clip${tasks.length}',
      quality: Quality.best,
    ).copyWith(phase: TaskPhase.polling);
    tasks = [...tasks, task];
    engine.add(tasks);
    await tester.pump();
    tasks = [
      for (final t in tasks)
        t.id == task.id ? t.copyWith(phase: TaskPhase.completed) : t,
    ];
    engine.add(tasks);
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(StarAskPrompt.settle);
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester, int n) async {
    for (var i = 0; i < n; i++) {
      await finishOne(tester);
    }
    await settle(tester);
  }

  testWidgets('**the guard**: after the third download the server completed, a '
      'moment later, a sheet over the library; put off, it waits', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await settle(tester);
    // Never at launch, with nothing downloaded.
    expect(find.byType(MTStarAsk), findsNothing);
    await finish(tester, 2);
    expect(find.byType(MTStarAsk), findsNothing);
    await finishOne(tester);
    // The clip just arrived is seen first.
    await tester.pump(StarAskPrompt.settle - const Duration(milliseconds: 1));
    expect(find.byType(MTStarAsk), findsNothing);
    await settle(tester);
    expect(find.text('Enjoying MeTube Super?'), findsOneWidget);
    await tester.tap(find.text(l.starAskLater));
    await tester.pumpAndSettle();
    expect(find.byType(MTStarAsk), findsNothing);
    await finish(tester, 1);
    expect(find.byType(MTStarAsk), findsNothing);
  });

  testWidgets('**the guard**: a download is counted once however often the '
      'list is broadcast, and one that failed or was cancelled is not', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await finishOne(tester);
    for (var i = 0; i < 5; i++) {
      engine.add(tasks);
      await tester.pump();
    }
    for (final phase in [TaskPhase.failed, TaskPhase.cancelled]) {
      tasks = [
        ...tasks,
        DownloadTask(
          inputUrl: 'https://youtu.be/${phase.name}',
          quality: Quality.best,
        ).copyWith(phase: phase),
      ];
      engine.add(tasks);
      await tester.pump();
    }
    await settle(tester);
    expect(await store.getInt(StarAsk.countKey), 1);
    expect(find.byType(MTStarAsk), findsNothing);
  });

  testWidgets('**the guard**: not on another tab; it stays due and asks back '
      'on the library', (tester) async {
    await tester.pumpWidget(app());
    router.go('/settings');
    await tester.pumpAndSettle();
    await finish(tester, 3);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await ask().isDue(), isTrue);
    router.go('/');
    await tester.pumpAndSettle();
    await finish(tester, 1);
    expect(find.byType(MTStarAsk), findsOneWidget);
  });

  testWidgets('**the guard**: never over a dialog, a sheet or a screen '
      'opened above the library', (tester) async {
    await tester.pumpWidget(app());
    final context = tester.element(find.text('library'));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(title: Text('a dialog')),
      ),
    );
    await tester.pumpAndSettle();
    await finish(tester, 3);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await ask().isDue(), isTrue);
    Navigator.of(context, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    unawaited(router.push('/player'));
    await tester.pumpAndSettle();
    await finish(tester, 1);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await ask().isDue(), isTrue);
    router.pop();
    await tester.pumpAndSettle();

    // A sheet on the library's own navigator, which the shell's count of
    // what stands above it does not see.
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => const Text('a sheet'),
      ),
    );
    await tester.pumpAndSettle();
    expect(MTRouteDepth.depth.value, 0);
    await finish(tester, 1);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await ask().isDue(), isTrue);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();

    await finish(tester, 1);
    expect(find.byType(MTStarAsk), findsOneWidget);
  });

  testWidgets('**the guard**: not while the app is behind another; coming '
      'back to it asks', (tester) async {
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await tester.pumpWidget(app());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await finish(tester, 3);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await ask().isDue(), isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byType(MTStarAsk), findsNothing);
    await settle(tester);
    expect(find.byType(MTStarAsk), findsOneWidget);
  });

  testWidgets('**the guard**: coming back to the app with nothing due opens '
      'nothing', (tester) async {
    await tester.pumpWidget(app());
    await finish(tester, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await store.getInt('star_ask_shown'), isNull);
  });

  testWidgets('**the guard**: the star opens the repository and ends it', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await finish(tester, 3);
    await tester.tap(find.text(l.starAskStar));
    await tester.pumpAndSettle();
    expect(opened, [StarAsk.repoUrl]);
    expect(find.byType(MTStarAsk), findsNothing);
    // Ended for good, not only put off for a month.
    expect(await store.getBool('star_ask_done'), isTrue);
    await finish(tester, 25);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await ask().isDue(), isFalse);
  });

  testWidgets('**the guard**: ideas and problems open GitHub\'s forms, and '
      'that is not a refusal', (tester) async {
    await tester.pumpWidget(app());
    await finish(tester, 3);
    await tester.tap(find.text(l.starAskIdeas));
    await tester.pumpAndSettle();
    expect(opened, [StarAsk.ideasUrl]);
    expect(await store.getBool('star_ask_done'), isNull);
  });

  testWidgets('**the guard**: "Don\'t show this again" ends it and opens '
      'nothing', (tester) async {
    await tester.pumpWidget(app());
    await finish(tester, 3);
    await tester.tap(find.text(l.starAskNever));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    expect(await store.getBool('star_ask_done'), isTrue);
    await finish(tester, 25);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await ask().isDue(), isFalse);
  });

  testWidgets('**the guard**: swiped away is "Maybe later", and the question '
      'is noted as put the moment it opens', (tester) async {
    await tester.pumpWidget(app());
    await finish(tester, 3);
    expect(find.byType(MTStarAsk), findsOneWidget);
    // Noted while it is still open: killed now, the app does not ask again
    // at the next download.
    expect(await ask().isDue(), isFalse);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(MTStarAsk), findsNothing);
    expect(opened, isEmpty);
    expect(await store.getBool('star_ask_done'), isNull);
  });

  testWidgets('**the guard**: a fault in the count or in the look only puts '
      'the question off, and is written to the log', (tester) async {
    final log = _Lines();
    final broken = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(_BrokenStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        loggerProvider.overrideWithValue(log),
        engineTasksProvider.overrideWith((ref) => engine.stream),
      ],
    );
    addTearDown(broken.dispose);
    await tester.pumpWidget(app(scope: broken));
    // The count cannot be kept, then the look cannot read whether it is due.
    await finishOne(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(
      log.lines.where((line) => line.contains('star question failed')),
      hasLength(2),
    );
  });

  test('**the guard**: the app puts the question over its library, and '
      'nowhere else', () {
    final sources = {
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          f.path.replaceAll(r'\', '/'): f.readAsStringSync(),
    };
    expect(
      sources['lib/router.dart'],
      contains('const StarAskPrompt(child: LibraryScreen())'),
    );
    final placed = [
      for (final MapEntry(:key, :value) in sources.entries)
        if (value.contains('StarAskPrompt(child:')) key,
    ];
    expect(placed, ['lib/router.dart']);
  });

  testWidgets('**the guard**: the sheet fits every phone, tablet and font, '
      'in both languages, day and night', (tester) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      for (final brightness in Brightness.values) {
        await expectNoOverflow(
          tester,
          () => KeyedSubtree(
            key: UniqueKey(),
            child: MaterialApp(
              locale: locale,
              localizationsDelegates: MTLocalizations.localizationsDelegates,
              supportedLocales: MTLocalizations.supportedLocales,
              theme: mtTheme(MTVariant.superApp, brightness),
              home: const Scaffold(body: _OpensSheet()),
            ),
          ),
        );
        expect(find.byType(MTStarAsk), findsOneWidget);
      }
    }
  });
}

/// A store that cannot be read, as a settings file gone wrong would be.
class _BrokenStore extends MemoryKeyValueStore {
  @override
  Future<Object?> get(String key) => throw StateError('unreadable');
}

/// The log held in memory, so the test needs no disk.
class _Lines extends MTLogger {
  _Lines() : super(filePath: '');

  final lines = <String>[];

  @override
  Future<void> log(
    String message, {
    LogLevel level = LogLevel.info,
    String? tag,
  }) async => lines.add(message);
}

/// Opens the real sheet as soon as it is on screen, as the prompt does.
class _OpensSheet extends StatefulWidget {
  const _OpensSheet();

  @override
  State<_OpensSheet> createState() => _OpensSheetState();
}

class _OpensSheetState extends State<_OpensSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showMTStarAskSheet(context, appName: starAskAppName);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
