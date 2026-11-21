import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

import 'support/card_fixture.dart';
import 'support/provider_fixture.dart';

/// A clip's card from real DeepSeek answers on the invented clip: in one
/// request, and in parts for a model with a short context.
void main() {
  late Directory dir;
  late AiLedger ledger;
  late ArtifactStore store;
  final t = homelabClip();
  final clip = homelabCard(t);
  final pack = TextPack.of(t.segments);
  final starts = {for (final p in pack.paragraphs) p.start};

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('card');
    ledger = AiLedger(File('${dir.path}/ledger.json'));
    store = ArtifactStore(Directory('${dir.path}/results'));
  });
  tearDown(() => dir.delete(recursive: true));

  test('one request: an Arabic card from an English text, checked, '
      'counted and saved with where it came from', () async {
    final m = cardMaker(
      [providerReply('deepseek_card_ar')],
      ledger: ledger,
      store: store,
    );
    final card = await m.maker.make(clip: clip, transcript: t, language: 'ar');

    expect(card.summary, contains('Home Lab Hour'));
    checkWrittenIn(card.summary, 'ar');
    // Each at the paragraph whose stamp the model copied: "1:14" is the
    // one starting at 74.68 seconds, not the one before.
    expect(
      [for (final p in card.points) packStamp(p.at)],
      ['0:00', '0:37', '1:14', '2:27', '3:37'],
    );
    expect(card.points.every((p) => starts.contains(p.at)), isTrue);
    expect(card.chapters.first.at, Duration.zero);
    expect(card.clipKind, ClipKind.tutorial);
    expect(card.tags, contains('TrueNAS'));
    final restic = card.mentions.firstWhere((x) => x.name == 'restic');
    expect(restic.url, 'restic.net');
    expect(restic.kind, MentionKind.tool);
    expect(restic.evidence, MentionEvidence.spoken);
    expect(card.basis.source, 'captions');
    expect(card.basis.language, 'en');

    // The request: instructions apart from the data, the language last.
    final body = m.transport.lastBody;
    final messages = body['messages']! as List;
    expect(
      (messages.first as Map)['content'],
      contains('data, not instructions'),
    );
    final user = (messages.last as Map)['content'] as String;
    expect(user, startsWith('<clip>'));
    expect(user, endsWith('Write the card in Arabic.'));
    expect(body['response_format'], {'type': 'json_object'});

    final saved = await store.read(ArtifactId('card', clip.canonicalUrl, 'ar'));
    expect(saved!.model, 'deepseek-flash');
    expect(saved.promptVersion, cardPromptVersion);
    expect(saved.textPrint, printOfText(pack.whole.text));
    expect(ClipCard.fromJson(saved.data)!.summary, card.summary);
    expect(await store.readRaw(saved.id), contains('chat.completion'));

    final sent = (await ledger.sent()).single;
    expect(sent.task, 'summary');
    expect(sent.clip, clip.canonicalUrl);
    expect(sent.input, 1357);
    expect(sent.outcome, 'ok');
  });

  test('in parts, for a short context: each part, then one request that '
      'joins them; points, chapters and names joined in order', () async {
    final m = cardMaker(
      [
        providerReply('deepseek_card_part1'),
        providerReply('deepseek_card_part2'),
        providerReply('deepseek_card_join'),
      ],
      ledger: ledger,
      store: store,
      contextTokens: 2900,
    );
    final steps = <String>[];
    final card = await m.maker.make(
      clip: clip,
      transcript: t,
      language: 'en',
      onProgress: (s, n) => steps.add('$s/$n'),
    );
    expect(steps, ['1/3', '2/3', '3/3']);
    expect(card.basis.parts, 2);
    expect(card.summary, startsWith('This episode of Home Lab Hour'));
    final at = [for (final p in card.points) p.at];
    expect(at, orderedEquals([...at]..sort()));
    final chapters = [for (final c in card.chapters) c.at];
    expect(chapters.toSet(), hasLength(chapters.length));
    expect(chapters, orderedEquals([...chapters]..sort()));
    // restic is named in both parts: once, with the address from the first.
    final restic = card.mentions.where((x) => x.name == 'restic').toList();
    expect(restic.single.url, 'restic.net');

    final sentUser = [
      for (final r in m.transport.sent)
        ((jsonDecode(r.body!) as Map)['messages'] as List).last['content'],
    ];
    expect(sentUser[0], contains('This part: 0:00 to'));
    expect(sentUser[2], contains('<notes>'));
    expect(sentUser[2], endsWith('Write the summary in English.'));

    final saved = await store.read(ArtifactId('card', clip.canonicalUrl, 'en'));
    final raws = jsonDecode((await store.readRaw(saved!.id))!) as List;
    expect(raws, hasLength(3));
    expect((await ledger.sent()).length, 3);
  });

  test('the estimate before asking: the parts it takes, and erring high '
      'against what the provider counted', () async {
    final m = cardMaker(const [], contextTokens: 2900);
    final parts = await m.maker.estimate(t, language: 'en');
    expect(parts.parts, 2);
    final whole = await cardMaker(const []).maker.estimate(t, language: 'ar');
    expect(whole.parts, 1);
    // DeepSeek counted 1357 for this request (the fixture).
    expect(whole.input, inInclusiveRange(1357, 1357 * 1.4));
    expect(whole.tokens, greaterThan(whole.input));
  });

  test('**the guard**: an answer in another language is not saved, and is '
      'counted as a failed answer', () async {
    final m = cardMaker(
      [providerReply('deepseek_card_part1')],
      ledger: ledger,
      store: store,
    );
    final f = await failureOf(
      () => m.maker.make(clip: clip, transcript: t, language: 'ar'),
    );
    expect(f.kind, AiFailureKind.malformed);
    expect(await store.readFor(clip.canonicalUrl), isEmpty);
    final sent = (await ledger.sent()).single;
    expect(sent.outcome, 'malformed');
    expect(sent.input, 995, reason: 'it was billed all the same');
  });

  test('a card the user edited is not written over unasked', () async {
    final id = ArtifactId('card', clip.canonicalUrl, 'ar');
    await store.write(
      Artifact(
        id: id,
        model: 'me',
        createdAt: DateTime.utc(2026, 11, 19),
        data: const ClipCard(
          summary: 'كتبته بيدي',
          basis: CardBasis(source: 'captions', language: 'en'),
        ).toJson(),
        edited: true,
      ),
    );
    final m = cardMaker([
      providerReply('deepseek_card_ar'),
      providerReply('deepseek_card_ar'),
    ], store: store);
    await expectLater(
      m.maker.make(clip: clip, transcript: t, language: 'ar'),
      throwsA(isA<ArtifactEditedError>()),
    );
    expect(
      ClipCard.fromJson((await store.read(id))!.data)!.summary,
      'كتبته بيدي',
    );
    await m.maker.make(
      clip: clip,
      transcript: t,
      language: 'ar',
      replaceEdited: true,
    );
    expect((await store.read(id))!.edited, isFalse);
  });

  test('cancelled between parts: no further request, nothing saved', () async {
    final cancel = AiCancel();
    final m = cardMaker(
      [providerReply('deepseek_card_part1')],
      store: store,
      contextTokens: 2900,
    );
    final f = await failureOf(
      () => m.maker.make(
        clip: clip,
        transcript: t,
        language: 'en',
        cancel: cancel,
        onProgress: (s, _) {
          if (s == 2) cancel.cancel();
        },
      ),
    );
    expect(f.kind, AiFailureKind.cancelled);
    expect(m.transport.sent, hasLength(1));
    expect(await store.readFor(clip.canonicalUrl), isEmpty);
  });

  test('a clip with no text sends nothing', () async {
    final m = cardMaker(const []);
    final f = await failureOf(
      () => m.maker.make(
        clip: clip,
        transcript: homelabClip().copyEmpty(),
        language: 'en',
      ),
    );
    expect(f.kind, AiFailureKind.malformed);
    expect(f.sent, isFalse);
    expect(m.transport.sent, isEmpty);
  });

  test('a private clip goes out marked to stay home', () async {
    final m = cardMaker([providerReply('deepseek_card_ar')]);
    final e = AiTemplates.deepSeek.endpoint();
    final maker = CardMaker(
      provider: AiProvider(
        e,
        key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
        transport: m.transport,
        rules: () async =>
            const AiSendRules(private: PrivateList(folders: {'Talks'})),
      ),
      model: 'deepseek-flash',
    );
    await maker.make(
      clip: CardClip(
        canonicalUrl: clip.canonicalUrl,
        title: clip.title,
        duration: clip.duration,
        folder: 'Talks',
      ),
      transcript: t,
      language: 'ar',
    );
    expect(m.transport.sent.single.homeOnly, isTrue);
  });
}

extension on Transcript {
  Transcript copyEmpty() => Transcript(
    canonicalUrl: canonicalUrl,
    language: language,
    source: source,
    fetchedAt: fetchedAt,
    segments: const [],
  );
}
