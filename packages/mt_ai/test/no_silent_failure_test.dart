import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/card_fixture.dart';
import 'support/provider_fixture.dart';

const _key = 'sk-test0000aaaa1111';

/// Hands back its replies, cancelling the job as each arrives: the clip
/// deleted while its answer was on the way.
final class _CancelOnReply implements AiTransport {
  _CancelOnReply(this.replies);

  final List<AiHttpResponse> replies;

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    cancel?.cancel();
    return replies.removeAt(0);
  }
}

/// No AI work fails in silence, and none goes on past a switch or a
/// deletion that should have stopped it.
void main() {
  late Directory dir;
  late ArtifactStore store;
  late AiBadReplies kept;
  final t = homelabClip();
  final clip = homelabCard(t);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('silent');
    store = ArtifactStore(Directory('${dir.path}/results'));
    kept = AiBadReplies(Directory('${dir.path}/bad_replies'));
  });
  tearDown(() => dir.delete(recursive: true));

  group('an answer that could not be read', () {
    test('**the guard**: is kept to be looked into, and the failure points '
        'at it', () async {
      final m = cardMaker(
        [providerReply('deepseek_card_part1')],
        store: store,
        badReplies: kept,
      );
      final f = await failureOf(
        () => m.maker.make(clip: clip, transcript: t, language: 'ar'),
      );
      expect(f.kind, AiFailureKind.malformed);
      expect(f.keptReply, isNotNull);
      final text = await kept.read(f.keptReply!);
      expect(text, startsWith('summary · deepseek-flash'));
      expect(text, contains('chat.completion'));
      expect(await store.readFor(clip.canonicalUrl), isEmpty);
    });

    test('only the last twenty are kept, the oldest going first', () async {
      var now = DateTime.utc(2026, 11, 22);
      final few = AiBadReplies(
        Directory('${dir.path}/few'),
        clock: () => now = now.add(const Duration(seconds: 1)),
      );
      final ids = [
        for (var i = 0; i < 22; i++)
          await few.keep(task: 'summary', model: 'm', why: 'w', raw: 'r$i'),
      ];
      expect(await few.count(), 20);
      expect(await few.read(ids.first), isNull);
      expect(await few.read(ids.last), endsWith('r21'));
    });

    test('go with "erase everything AI made"', () async {
      await kept.keep(task: 'summary', model: 'm', why: 'w', raw: 'r');
      await AiMade(artifacts: store, badReplies: kept).erase();
      expect(await kept.count(), 0);
    });

    test('a name that is not one of its own reads nothing', () async {
      expect(await kept.read(r'..\ledger'), isNull);
    });
  });

  test('**the guard**: an answer that arrives after its clip was deleted '
      'is not kept as a card', () async {
    final m = cardMaker(
      const [],
      store: store,
      via: _CancelOnReply([providerReply('deepseek_card_ar')]),
    );
    final f = await failureOf(
      () => m.maker.make(
        clip: clip,
        transcript: t,
        language: 'ar',
        cancel: AiCancel(),
      ),
    );
    expect(f.kind, AiFailureKind.cancelled);
    expect(await store.readFor(clip.canonicalUrl), isEmpty);
  });

  group('"local only" turned on while a job runs', () {
    test('**the guard**: the next request goes out held inside the '
        'home', () async {
      var rules = AiSendRules.open;
      final transport = FakeTransport([
        providerReply('deepseek_openai_no_thinking'),
        providerReply('deepseek_openai_no_thinking'),
      ]);
      final e = AiTemplates.deepSeek.endpoint();
      final p = AiProvider(
        e,
        key: AiKey(e.host, AiSecret(_key)),
        transport: transport,
        rules: () async => rules,
      );
      const ask = AiRequest(model: 'm', user: 'summarise');
      await p.complete(ask);
      rules = const AiSendRules(localOnly: true);
      await p.complete(ask);
      expect(transport.sent.map((r) => r.localOnly), [false, true]);
    });

    test('and a request held so reaches nothing on the internet', () async {
      final e = AiTemplates.deepSeek.endpoint();
      final f = await failureOf(
        () => AiHttp(e, lookup: (_) async => [InternetAddress('8.8.8.8')]).send(
          AiHttpRequest(
            'POST',
            e.chatUri,
            body: '{}',
            homeOnly: true,
            localOnly: true,
          ),
        ),
      );
      expect(f.kind, AiFailureKind.blockedBySetting);
      expect(f.blockedBy, AiBlockedBy.localOnly);
      expect(f.sent, isFalse);
    });
  });

  group('the diagnostic log', () {
    late List<(String, bool)> lines;
    void log(String line, {required bool failed}) => lines.add((line, failed));
    setUp(() => lines = []);

    test(
      '**the guard**: one line per request, saying what, where, which '
      'model, how it ended and the tokens, and nothing of the text',
      () async {
        final m = cardMaker([providerReply('deepseek_card_ar')], log: log);
        await m.maker.make(clip: clip, transcript: t, language: 'ar');
        final (line, failed) = lines.single;
        expect(failed, isFalse);
        expect(line, startsWith('summary · api.deepseek.com · deepseek-flash'));
        expect(line, contains(' · ok · 1357 in / '));
        expect(line, matches(RegExp(r' · \d+\.\d s$')));
        expect(line, isNot(contains('Home Lab')));
        expect(line, isNot(contains(_key)));
      },
    );

    test('**the guard**: a log that cannot be written does not fail the '
        'request', () async {
      final m = cardMaker(
        [providerReply('deepseek_card_ar')],
        store: store,
        log: (_, {required failed}) => throw StateError('no log here'),
      );
      await m.maker.make(clip: clip, transcript: t, language: 'ar');
      expect(await store.readFor(clip.canonicalUrl), hasLength(1));
    });

    test('a failure is written with its kind, the key out of it', () async {
      final m = cardMaker([
        AiHttpResponse(
          status: 401,
          contentType: 'application/json',
          body:
              '{"error":{"message":"Your api key: $_key is invalid",'
              '"type":"authentication_error"}}',
        ),
      ], log: log);
      await failureOf(
        () => m.maker.make(clip: clip, transcript: t, language: 'ar'),
      );
      final (line, failed) = lines.single;
      expect(failed, isTrue);
      expect(line, contains('keyRejected · HTTP 401'));
      expect(line, isNot(contains(_key)));
    });
  });
}
