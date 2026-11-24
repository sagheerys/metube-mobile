import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late File file;
  final now = DateTime.utc(2026, 11, 24, 22);
  AiQueue open() => AiQueue(file, clock: () => now);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mt_ai_batch_');
    file = File('${dir.path}/ai/queue.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<AiBatch> folder(AiQueue q, List<String> urls, {bool trial = false}) =>
      q.addBatch(
        task: 'summary',
        scope: 'folder:Courses',
        label: 'Courses',
        language: 'ar',
        host: 'api.deepseek.com',
        model: 'deepseek-flash',
        urls: urls,
        trial: trial,
      );

  /// Work that fails the clips in [failing] and does the rest.
  AiQueueRunner runner(AiQueue q, {Set<String> failing = const {}}) =>
      AiQueueRunner(q, (job, cancel) async {
        if (failing.contains(job.canonicalUrl)) {
          throw AiFailure(AiFailureKind.refused);
        }
      });

  test('**the guard**: a folder becomes one job per clip, and the batch '
      'counts them as they finish, though done jobs leave the queue', () async {
    final q = open();
    final b = await folder(q, ['u1', 'u2', 'u3']);
    expect(b.total, 3);
    expect((await q.jobs()).every((j) => j.batch == b.id), isTrue);
    await runner(q, failing: {'u2'}).drain();
    final c = (await q.batchCounts(b.id))!;
    expect(c.done, 2);
    expect(c.failed, 1);
    expect(c.finished, isTrue);
    expect(c.notDone, 1);
  });

  test('**the guard**: resumes after the app closes: a reopened queue '
      'holds the batch, its count and what is left', () async {
    final q = open();
    final b = await folder(q, ['u1', 'u2', 'u3']);
    await runner(q).runOnce();
    final again = open();
    expect((await again.batches()).single.done, 1);
    expect((await again.batchCounts(b.id))!.waiting, 2);
    await runner(again).drain();
    expect((await again.batchCounts(b.id))!.done, 3);
  });

  test('**the guard**: a paused batch waits while the rest of the queue '
      'runs, and goes on when let go', () async {
    final q = open();
    final b = await folder(q, ['u1', 'u2']);
    await q.add(
      task: 'summary',
      canonicalUrl: 'single',
      language: 'ar',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
    );
    await q.pauseBatch(b.id, paused: true);
    await runner(q).drain();
    expect((await q.batchCounts(b.id))!.waiting, 2);
    expect(
      (await q.jobs()).map((j) => j.canonicalUrl),
      isNot(contains('single')),
    );
    final reopened = open();
    expect((await reopened.batches()).single.paused, isTrue);
    await reopened.pauseBatch(b.id, paused: false);
    await runner(reopened).drain();
    expect((await reopened.batchCounts(b.id))!.done, 2);
  });

  test('**the guard**: stopping lets go of what waits and keeps what was '
      'done; a clip already asked for is not counted twice', () async {
    final q = open();
    await q.add(
      task: 'summary',
      canonicalUrl: 'u1',
      language: 'ar',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
    );
    final b = await folder(q, ['u1', 'u2', 'u3']);
    expect(b.total, 2, reason: 'u1 is already waiting on its own');
    await runner(q).runOnce();
    await runner(q).runOnce();
    expect(await q.cancelBatch(b.id), isNull);
    final c = (await q.batchCounts(b.id))!;
    expect(c.done, 1);
    expect(c.waiting, 0);
    await q.dismissBatch(b.id);
    expect(await q.batches(), isEmpty);
  });

  test('a trial batch says so, and its record reads back whole', () async {
    final q = open();
    await folder(q, ['u1'], trial: true);
    final read = (await open().batches()).single;
    expect(read.trial, isTrue);
    expect(read.scope, 'folder:Courses');
    expect(read.label, 'Courses');
    expect(AiBatch.fromJson({'id': 'x'}), isNull);
  });
}
