import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late File file;
  var now = DateTime.utc(2026, 11, 20, 10);
  AiLedger ledger() => AiLedger(file, clock: () => now);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mt_ai_ledger_');
    file = File('${dir.path}/ai/ledger.json');
    now = DateTime.utc(2026, 11, 20, 10);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  const card = AiUsage(input: 3000, output: 300, cachedInput: 1000);

  test('tokens by month, task and model, as the provider counted', () async {
    final l = ledger();
    await l.record(
      task: 'card',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
      usage: card,
    );
    await l.record(
      task: 'tags',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
      usage: const AiUsage(input: 400, output: 20),
    );
    final m = await l.month();
    expect(m.byTask['card']!.input, 3000);
    expect(m.byTask['tags']!.requests, 1);
    expect(m.byModel['deepseek-flash']!.tokens, 3720);
    expect(m.total.requests, 2);
    now = DateTime.utc(2026, 12, 1);
    expect((await l.month()).total.requests, 0, reason: 'a new month');
  });

  test('writes in a burst all land', () async {
    final l = ledger();
    await Future.wait([
      for (var i = 0; i < 25; i++)
        l.record(
          task: 'tags',
          host: 'h',
          model: 'm',
          usage: const AiUsage(input: 10, output: 1),
        ),
    ]);
    expect((await l.month()).total.requests, 25);
  });

  test('the sent log has no content, and a failed send is in it', () async {
    final l = ledger();
    await l.record(
      task: 'card',
      host: 'api.deepseek.com',
      model: 'm',
      usage: card,
      clip: 'c_0123',
    );
    await l.record(
      task: 'card',
      host: 'api.deepseek.com',
      model: 'm',
      usage: const AiUsage(),
      outcome: 'cutAfterSend',
    );
    final sent = await l.sent();
    expect(sent.first.outcome, 'cutAfterSend', reason: 'newest first');
    expect(sent.last.clip, 'c_0123');
    expect(file.readAsStringSync(), isNot(contains('summary')));
  });

  test('an amount only when every model has a price', () async {
    final l = ledger();
    await l.record(task: 'card', host: 'h', model: 'a', usage: card);
    final m = await l.month();
    const price = AiPrice(input: 1, output: 4, cachedInput: 0.1);
    // 2000 fresh input + 1000 cached + 300 output, per million.
    expect(AiLedger.amountOf(m, {'a': price}), closeTo(0.0033, 1e-9));
    await l.record(task: 'card', host: 'h', model: 'b', usage: card);
    expect(AiLedger.amountOf(await l.month(), {'a': price}), isNull);
  });

  test('the cap, in tokens or in an amount', () async {
    final l = ledger();
    await l.record(task: 'card', host: 'h', model: 'a', usage: card);
    final m = await l.month();
    expect(AiLedger.used(m, const AiBudget(), const {}), isNull);
    expect(AiLedger.used(m, const AiBudget(tokens: 3300), const {}), 1.0);
    expect(
      AiLedger.used(m, const AiBudget(amount: 0.01), {
        'a': const AiPrice(input: 1, output: 4),
      }),
      closeTo(0.42, 0.01),
    );
  });

  test('the estimate learns from what the provider counted', () async {
    final l = ledger();
    expect(await l.corrected('h', 'ar', 1000), 1000, reason: 'nothing yet');
    for (var i = 0; i < 3; i++) {
      await l.record(
        task: 'card',
        host: 'h',
        model: 'm',
        language: 'ar',
        estimated: 1000,
        usage: const AiUsage(input: 1500, output: 1),
      );
    }
    expect(await l.corrected('h', 'ar', 1000), 1500);
    expect(await l.corrected('h', 'en', 1000), 1000, reason: 'per language');
  });

  test('a damaged file is set aside, not lost', () async {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('{"months": {');
    final l = ledger();
    expect((await l.month()).total.requests, 0);
    expect(File('${file.path}.damaged').existsSync(), isTrue);
    await l.record(task: 't', host: 'h', model: 'm', usage: card);
    expect((await l.month()).total.requests, 1);
  });

  test('old months and old sends are trimmed', () async {
    final l = ledger();
    for (var i = 0; i < 26; i++) {
      now = DateTime.utc(2024, 1 + i, 2);
      await l.record(task: 't', host: 'h', model: 'm', usage: card);
    }
    expect((await l.month(DateTime.utc(2024, 1, 2))).total.requests, 0);
    expect((await l.month(DateTime.utc(2026, 2, 2))).total.requests, 1);
  });
}
