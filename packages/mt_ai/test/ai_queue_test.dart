import 'dart:async';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late File file;
  var now = DateTime.utc(2026, 11, 20, 10);
  AiQueue open() => AiQueue(file, clock: () => now);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mt_ai_queue_');
    file = File('${dir.path}/ai/queue.json');
    now = DateTime.utc(2026, 11, 20, 10);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<AiJob> add(AiQueue q, String url, {String task = 'card'}) => q.add(
    task: task,
    canonicalUrl: url,
    language: 'ar',
    host: 'api.deepseek.com',
    model: 'deepseek-flash',
  );

  /// A runner whose work fails with the kinds given, then succeeds.
  AiQueueRunner runner(
    AiQueue q,
    List<AiFailure?> outcomes, {
    List<AiJob>? seen,
  }) => AiQueueRunner(q, (job, cancel) async {
    seen?.add(job);
    final f = outcomes.isEmpty ? null : outcomes.removeAt(0);
    if (f != null) throw f;
  });

  test('two requests for the same result make one job', () async {
    final q = open();
    final a = await add(q, 'u1');
    final b = await add(q, 'u1');
    expect(b.id, a.id);
    await add(q, 'u1', task: 'tags');
    expect(await q.jobs(), hasLength(2));
  });

  test('a job keeps the provider it was given when added', () async {
    final q = open();
    await add(q, 'u1');
    final seen = <AiJob>[];
    await runner(q, [], seen: seen).drain();
    expect(seen.single.host, 'api.deepseek.com');
    expect(seen.single.model, 'deepseek-flash');
    expect(await q.jobs(), isEmpty, reason: 'done jobs leave the file');
  });

  test('**the guard**: read by several at the same moment, as at start-up, '
      'the file is read once: its batch is not doubled', () async {
    final q = open();
    await q.addBatch(
      task: 'summary',
      scope: 'library',
      label: '',
      language: 'ar',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
      urls: ['u1', 'u2'],
    );
    final again = open();
    await Future.wait([
      again.batches(),
      again.problems(),
      again.held(),
      again.stopped(),
      again.jobs(),
    ]);
    expect(await again.batches(), hasLength(1));
    expect(await again.jobs(), hasLength(2));
  });

  test('outlives the app: a reopened queue holds its jobs', () async {
    final q = open();
    await add(q, 'u1');
    await add(q, 'u2');
    expect(await open().jobs(), hasLength(2));
  });

  test('a job left running with no heartbeat runs again', () async {
    final q = open();
    final j = await add(q, 'u1');
    await q.put(j.copyWith(state: AiJobState.running, heartbeatAt: now));
    now = now.add(const Duration(minutes: 1));
    expect(
      (await open().jobs()).single.state,
      AiJobState.running,
      reason: 'still alive',
    );
    now = now.add(const Duration(minutes: 5));
    final back = (await open().jobs()).single;
    expect(back.state, AiJobState.waiting);
    expect(back.interrupted, isTrue);
  });

  test(
    'a provider that is down is tried again after a wait, then given up',
    () async {
      final q = open();
      await add(q, 'u1');
      final r = runner(q, [
        for (var i = 0; i < 4; i++) AiFailure(AiFailureKind.providerDown),
      ]);
      await r.runOnce();
      final waiting = (await q.jobs()).single;
      expect(waiting.state, AiJobState.waiting);
      expect(waiting.nextAt, now.add(const Duration(seconds: 5)));
      expect(await r.runOnce(), isFalse, reason: 'not due yet');
      for (var i = 0; i < 3; i++) {
        now = now.add(const Duration(minutes: 10));
        await r.runOnce();
      }
      final failed = (await q.jobs()).single;
      expect(failed.state, AiJobState.failed);
      expect(failed.attempts, 4, reason: 'three retries at most');
      expect(await q.stopped(), isNull, reason: 'the queue carries on');
    },
  );

  test("the provider's own wait is used", () async {
    final q = open();
    await add(q, 'u1');
    await runner(q, [
      AiFailure(
        AiFailureKind.rateLimited,
        retryAfter: const Duration(seconds: 40),
      ),
    ]).runOnce();
    expect(
      (await q.jobs()).single.nextAt,
      now.add(const Duration(seconds: 40)),
    );
  });

  test('a rejected key stops the whole queue at once', () async {
    final q = open();
    await add(q, 'u1');
    await add(q, 'u2');
    final r = runner(q, [AiFailure(AiFailureKind.keyRejected)]);
    await r.drain();
    expect((await q.stopped())!.kind, AiFailureKind.keyRejected);
    expect((await q.jobs()).last.state, AiJobState.waiting, reason: 'held');
    await q.resume();
    await r.drain();
    expect((await q.jobs()).map((j) => j.state), [AiJobState.failed]);
  });

  test('a day of free requests used up waits until tomorrow', () async {
    final q = open();
    await add(q, 'u1');
    await runner(q, [AiFailure(AiFailureKind.dailyQuota)]).runOnce();
    final stop = (await q.stopped())!;
    expect(stop.until, DateTime.utc(2026, 11, 21));
    expect((await q.jobs()).single.state, AiJobState.waiting);
    now = DateTime.utc(2026, 11, 21, 0, 1);
    expect(await q.stopped(), isNull, reason: 'resumes by itself');
  });

  test('five failures of one kind in a row stop the queue', () async {
    final q = open();
    for (var i = 0; i < 6; i++) {
      await add(q, 'u$i');
    }
    final r = runner(q, [
      for (var i = 0; i < 6; i++) AiFailure(AiFailureKind.malformed),
    ]);
    // Each malformed job is tried twice; the fifth failure stops it.
    for (var i = 0; i < 10 && await q.stopped() == null; i++) {
      now = now.add(const Duration(minutes: 1));
      await r.runOnce();
    }
    expect((await q.stopped())!.kind, AiFailureKind.malformed);
  });

  test('refusals do not count towards stopping the queue', () async {
    final q = open();
    for (var i = 0; i < 6; i++) {
      await add(q, 'u$i');
    }
    await runner(q, [
      for (var i = 0; i < 6; i++) AiFailure(AiFailureKind.refused),
    ]).drain();
    expect(await q.stopped(), isNull);
    expect((await q.problems())[AiFailureKind.refused], hasLength(6));
  });

  test('problems grouped, retried or skipped as a group', () async {
    final q = open();
    await add(q, 'u1');
    await add(q, 'u2');
    await runner(q, [
      AiFailure(AiFailureKind.refused),
      AiFailure(AiFailureKind.refused),
    ]).drain();
    expect(await q.retry(AiFailureKind.refused), 2);
    expect(
      (await q.jobs()).every((j) => j.state == AiJobState.waiting),
      isTrue,
    );
    await runner(q, [
      AiFailure(AiFailureKind.refused),
      AiFailure(AiFailureKind.refused),
    ]).drain();
    expect(await q.skip(AiFailureKind.refused), 2);
    expect(await q.jobs(), isEmpty);
  });

  test('a deleted clip takes its jobs with it', () async {
    final q = open();
    await add(q, 'u1');
    await add(q, 'u1', task: 'tags');
    await add(q, 'u2');
    expect(await q.dropClip('u1'), 2);
    expect((await q.jobs()).single.canonicalUrl, 'u2');
  });

  test(
    '"local only" stops a running job now, and it waits, not lost',
    () async {
      final q = open();
      await add(q, 'u1');
      final started = Completer<void>();
      late AiQueueRunner r;
      r = AiQueueRunner(q, (job, cancel) async {
        started.complete();
        await cancel.whenCancelled;
        throw AiFailure(AiFailureKind.cancelled, sent: true);
      });
      final run = r.runOnce();
      await started.future;
      await r.stopNow(kind: AiFailureKind.blockedBySetting);
      await run;
      final j = (await q.jobs()).single;
      expect(j.state, AiJobState.waiting);
      expect(j.attempts, 0, reason: 'the try is not counted');
      expect((await q.stopped())!.kind, AiFailureKind.blockedBySetting);
    },
  );

  test('**the guard**: the monthly cap holds a job, not fails it, and the '
      'queue keeps why it stopped after the app closes', () async {
    final q = open();
    await add(q, 'u1');
    await runner(q, [
      AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.monthlyCap,
      ),
    ]).runOnce();
    final j = (await q.jobs()).single;
    expect(j.state, AiJobState.waiting, reason: 'it goes on once raised');
    expect(j.attempts, 0, reason: 'nothing was sent');
    final stop = (await open().stopped())!;
    expect(stop.kind, AiFailureKind.blockedBySetting);
    expect(stop.blockedBy, AiBlockedBy.monthlyCap);
  });

  test('"stop all AI" is kept as the reason a queue stopped', () async {
    final q = open();
    await runner(q, []).stopNow(
      kind: AiFailureKind.blockedBySetting,
      blockedBy: AiBlockedBy.aiOff,
    );
    expect((await open().stopped())!.blockedBy, AiBlockedBy.aiOff);
  });

  test('the user cancels a job', () async {
    final q = open();
    final j = await add(q, 'u1');
    await runner(q, []).cancel(j.id);
    expect((await q.jobs()).single.state, AiJobState.cancelled);
    expect(await q.next(), isNull);
  });

  test('every kind of failure ends the job somewhere visible', () async {
    for (final kind in AiFailureKind.values) {
      now = DateTime.utc(2026, 11, 20, 10);
      final q = AiQueue(
        File('${dir.path}/k_${kind.name}.json'),
        clock: () => now,
      );
      await add(q, 'u1');
      final r = runner(q, [for (var i = 0; i < 5; i++) AiFailure(kind)]);
      for (var i = 0; i < 5; i++) {
        now = now.add(const Duration(hours: 1));
        await q.resume();
        await r.runOnce();
      }
      final j = (await q.jobs()).single;
      expect(j.state, isNot(AiJobState.running), reason: kind.name);
      if (j.state == AiJobState.failed) {
        expect(j.failure, kind, reason: kind.name);
      }
    }
  });

  group('the daily cap on automatic work', () {
    Future<void> addAuto(AiQueue q, int n) async {
      for (var i = 0; i < n; i++) {
        await q.add(
          task: 'tags',
          canonicalUrl: 'new$i',
          language: 'ar',
          host: 'api.deepseek.com',
          model: 'deepseek-flash',
          automatic: true,
        );
      }
    }

    AiQueueRunner capped(AiQueue q, List<AiJob> seen, {int? cap = 3}) =>
        AiQueueRunner(
          q,
          (job, _) async => seen.add(job),
          autoPerDay: () async => cap,
        );

    test('**the guard**: past the cap, automatic jobs wait for a yes; what '
        'the user asked for runs regardless', () async {
      final q = open();
      await addAuto(q, 5);
      await add(q, 'asked');
      final seen = <AiJob>[];
      await capped(q, seen).drain();
      expect(seen.where((j) => j.automatic), hasLength(3));
      expect(seen.map((j) => j.canonicalUrl), contains('asked'));
      final held = await q.held();
      expect(held, hasLength(2));
      expect(held.first.failure, AiFailureKind.blockedBySetting);
      expect(held.first.failureDetails, contains('dailyCap'));
    });

    test('the yes runs them beyond the cap', () async {
      final q = open();
      await addAuto(q, 5);
      final seen = <AiJob>[];
      await capped(q, seen).drain();
      expect(await q.approveHeld(), 2);
      await capped(q, seen).drain();
      expect(seen, hasLength(5));
      expect(await q.held(), isEmpty);
    });

    test('**the guard**: "skip them" lets the held jobs go, and only '
        'them', () async {
      final q = open();
      await addAuto(q, 5);
      await add(q, 'asked');
      await capped(q, <AiJob>[], cap: 0).drain();
      expect(await q.skipHeld(), 5);
      expect(await q.held(), isEmpty);
      expect(await q.jobs(), isEmpty, reason: 'the asked job ran');
      final seen = <AiJob>[];
      await capped(q, seen).drain();
      expect(seen, isEmpty, reason: 'nothing was sent for the skipped');
    });

    test('a new day starts a new count, and it outlives the app', () async {
      final q = open();
      await addAuto(q, 3);
      await capped(q, []).drain();
      expect(await open().autoToday(), 3);
      now = now.add(const Duration(days: 1));
      expect(await open().autoToday(), 0);
      await addAuto(q, 1);
      final seen = <AiJob>[];
      await capped(open(), seen).drain();
      expect(seen, hasLength(1));
    });

    test('no cap, as for a provider at home: nothing is held', () async {
      final q = open();
      await addAuto(q, 5);
      final seen = <AiJob>[];
      await capped(q, seen, cap: null).drain();
      expect(seen, hasLength(5));
    });
  });
}
