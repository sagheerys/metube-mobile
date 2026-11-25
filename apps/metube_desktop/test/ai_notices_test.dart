import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/ai_ends.dart';
import 'package:metube_desktop/data/ai/batch_jobs.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/notices.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/ai/ai_notices_wiring.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

class _Port implements NoticePort {
  final shown = <EmberNotice>[];

  @override
  Future<void> show(EmberNotice notice) async => shown.add(notice);
}

/// The batches as a test sets them, one state after another.
final class _Batches extends BatchJobs {
  _Batches(this.first);

  final BatchesState first;

  @override
  BatchesState build() => first;

  void put(BatchesState next) => state = next;
}

BatchView _view(String id, {int done = 10, int waiting = 0, int failed = 0}) =>
    (
      batch: AiBatch(
        id: id,
        task: 'summary',
        scope: 'folder:Courses',
        label: 'Courses',
        language: 'ar',
        total: done + waiting + failed,
        createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
        done: done,
      ),
      counts: (
        total: done + waiting + failed,
        done: done,
        waiting: waiting,
        failed: failed,
        cancelled: 0,
      ),
    );

void main() {
  late _Port port;
  late bool inFront;
  late ProviderContainer c;

  Future<MTLocalizations> pump(
    WidgetTester tester, {
    BatchesState first = (views: const [], stop: null),
  }) async {
    port = _Port();
    inFront = false;
    c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        noticePortProvider.overrideWithValue(port),
        windowInFrontProvider.overrideWithValue(() async => inFront),
        bringWindowBackProvider.overrideWithValue(() async {}),
        batchJobsProvider.overrideWith(() => _Batches(first)),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: const AiNoticesWiring(child: SizedBox()),
        ),
      ),
    );
    return MTLocalizations.of(tester.element(find.byType(SizedBox)));
  }

  Future<void> end(
    WidgetTester tester,
    AiWork work, {
    int seconds = 40,
    AiFailure? failure,
  }) async {
    c
        .read(aiEndsProvider.notifier)
        .report(
          work,
          canonicalUrl: 'https://youtu.be/k',
          title: 'Mechanical Keyboards, Explained',
          started: DateTime.now().subtract(Duration(seconds: seconds)),
          failure: failure,
          language: 'ar',
        );
    await tester.runAsync(pumpEventQueue);
  }

  testWidgets('**the guard**: a long translation that ends while the window '
      'is away says so; a short summary does not, its failure does', (
    tester,
  ) async {
    final l = await pump(tester);
    await end(tester, AiWork.translate);
    expect(port.shown, hasLength(1));
    expect(port.shown.single.title, contains('Translated'));
    expect(port.shown.single.onClick, isNotNull);
    await end(tester, AiWork.summary, seconds: 5);
    expect(port.shown, hasLength(1));
    await end(
      tester,
      AiWork.summary,
      seconds: 5,
      failure: AiFailure(AiFailureKind.outOfCredit),
    );
    expect(port.shown, hasLength(2));
    expect(
      port.shown.last.title,
      l.aiNoticeSummaryFailed(mtName('Mechanical Keyboards, Explained')),
    );
  });

  testWidgets('**the guard**: a batch tells its end once, with what did not '
      'finish; one already whole when Ember opened says nothing', (
    tester,
  ) async {
    final l = await pump(tester, first: (views: [_view('old')], stop: null));
    final batches = c.read(batchJobsProvider.notifier) as _Batches;
    batches.put((views: [_view('old'), _view('b', waiting: 4)], stop: null));
    await tester.runAsync(pumpEventQueue);
    expect(port.shown, isEmpty, reason: 'still running');
    final whole = _view('b', done: 69, failed: 2);
    batches.put((views: [_view('old'), whole], stop: null));
    await tester.runAsync(pumpEventQueue);
    batches.put((views: [_view('old'), whole], stop: null));
    await tester.runAsync(pumpEventQueue);
    expect(port.shown, hasLength(1));
    expect(port.shown.single.body, contains(l.batchDone(69, 71)));
    expect(port.shown.single.body, contains(l.batchDoneMissed(2)));
  });

  testWidgets('**the guard**: a queue stopped for credit says so at once; one '
      'the user stopped with a privacy switch says nothing', (tester) async {
    await pump(tester, first: (views: [_view('b', waiting: 9)], stop: null));
    final batches = c.read(batchJobsProvider.notifier) as _Batches;
    AiQueueStop stop(AiFailureKind kind, [AiBlockedBy? by]) =>
        (kind: kind, at: DateTime.now(), until: null, blockedBy: by);
    batches.put((
      views: [_view('b', waiting: 9)],
      stop: stop(AiFailureKind.blockedBySetting, AiBlockedBy.aiOff),
    ));
    await tester.runAsync(pumpEventQueue);
    expect(port.shown, isEmpty);
    batches.put((views: [_view('b', waiting: 9)], stop: null));
    batches.put((
      views: [_view('b', waiting: 9)],
      stop: stop(AiFailureKind.outOfCredit),
    ));
    await tester.runAsync(pumpEventQueue);
    expect(port.shown, hasLength(1));
  });

  testWidgets('nothing while the window is in front, or with the switch '
      'off', (tester) async {
    await pump(tester);
    inFront = true;
    await end(
      tester,
      AiWork.translate,
      failure: AiFailure(AiFailureKind.unknown),
    );
    expect(port.shown, isEmpty);
    inFront = false;
    await tester.runAsync(
      () => c.read(aiProviderStoreProvider).setNoticesOn(false),
    );
    await end(tester, AiWork.translate);
    expect(port.shown, isEmpty);
  });
}
