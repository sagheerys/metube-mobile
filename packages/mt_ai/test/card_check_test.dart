import 'dart:convert';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/card_fixture.dart';
import 'support/provider_fixture.dart';

/// What the app checks in a card answer itself, whatever the model says.
void main() {
  final t = homelabClip();
  final pack = TextPack.of(t.segments);
  final sent = cardContent(
    homelabCard(t),
    pack.whole,
    const CardWishes(),
    language: 'English',
  );
  const basis = CardBasis(source: 'captions', language: 'en');

  ClipCard read(Map<String, Object?> answer, {String language = 'en'}) =>
      readCard(
        jsonEncode(answer),
        paragraphs: pack.paragraphs,
        sent: sent,
        duration: t.segments.last.end,
        basis: basis,
        language: language,
      );

  group('**the guard**: no address the text did not write', () {
    ClipCard named(Object? url) => read(
      cardAnswer(
        mentions: [
          {'name': 'restic', 'kind': 'tool', 'at': '1:52', 'url': url},
        ],
      ),
    );

    test('an invented one is dropped, the name kept', () {
      final m = named('https://restic-backup.io/download').mentions.single;
      expect(m.name, 'restic');
      expect(m.url, isNull);
    });

    test('one written in the text stays', () {
      expect(
        named('github.com/restic/restic').mentions.single.url,
        'github.com/restic/restic',
      );
    });

    test('a scheme the model added is not a new address: kept as the text '
        'wrote it', () {
      expect(named('https://restic.net').mentions.single.url, 'restic.net');
      expect(named('https://restic.net/').mentions.single.url, 'restic.net');
    });

    test('a longer address on a written name is invented', () {
      expect(named('https://restic.net/download').mentions.single.url, isNull);
      expect(named('https://net').mentions.single.url, isNull);
    });

    test('nothing that runs, nothing with spaces', () {
      for (final url in [
        'javascript:alert(1)',
        'file:///C:/Windows',
        'restic .net',
        42,
      ]) {
        expect(named(url).mentions.single.url, isNull, reason: '$url');
      }
      // Not even when the text itself wrote it.
      expect(
        literalUrl('javascript:alert(1)', 'go to javascript:alert(1)'),
        isNull,
      );
    });
  });

  group('**the guard**: moments only from the text that was sent', () {
    test('a stamp names its paragraph; one past the end is dropped', () {
      final card = read(
        cardAnswer(
          points: [
            {'at': '1:14', 'text': 'Snapshots.'},
            {'at': '1:30', 'text': 'Inside a paragraph.'},
            {'at': '99:00', 'text': 'Made up.'},
            {'at': 'soon', 'text': 'No stamp.'},
            {'at': 113, 'text': 'Seconds, as a number.'},
          ],
        ),
      );
      expect([for (final p in card.points) packStamp(p.at)], ['1:14', '1:52']);
      expect(card.points.first.at, pack.paragraphs[2].start);
    });

    test('one point to a moment', () {
      final card = read(
        cardAnswer(
          points: [
            {'at': '1:14', 'text': 'One.'},
            {'at': '1:20', 'text': 'The same paragraph.'},
          ],
        ),
      );
      expect(card.points.single.text, 'One.');
    });

    test('chapters in order, one to a moment', () {
      final card = read(
        cardAnswer(
          chapters: [
            {'at': '0:00', 'title': 'Start'},
            {'at': '2:27', 'title': 'Off site'},
            {'at': '1:14', 'title': 'Back in time'},
            {'at': '2:30', 'title': 'Same paragraph'},
            {'at': '3:37', 'title': 'Restore'},
          ],
        ),
      );
      expect(
        [for (final c in card.chapters) c.title],
        ['Start', 'Off site', 'Restore'],
      );
    });

    test('a clip of unknown length is held to its text', () {
      final card = readCard(
        jsonEncode(
          cardAnswer(
            points: [
              {'at': '5:29', 'text': 'Last.'},
              {'at': '7:00', 'text': 'Past the text.'},
            ],
          ),
        ),
        paragraphs: pack.paragraphs,
        sent: sent,
        duration: Duration.zero,
        basis: basis,
        language: 'en',
      );
      expect(card.points.single.text, 'Last.');
    });
  });

  group('**the guard**: the card is in the language asked for', () {
    test('an English paragraph for an Arabic card fails', () {
      expect(
        () => read(cardAnswer(), language: 'ar'),
        throwsA(
          isA<AiFailure>().having(
            (f) => f.kind,
            'kind',
            AiFailureKind.malformed,
          ),
        ),
      );
    });

    test('the joining request too', () {
      final part = read(cardAnswer());
      expect(
        () => joinCards(
          jsonEncode({'summary': cardAnswer()['summary'], 'type': 'tutorial'}),
          [part, part],
          length: CardLength.medium,
          basis: basis,
          language: 'ar',
        ),
        throwsA(isA<AiFailure>()),
      );
    });

    test('Latin names inside an Arabic paragraph are fine', () {
      final card = read(
        cardAnswer(
          summary:
              'حلقة عن النسخ الاحتياطي في المختبر المنزلي باستخدام TrueNAS '
              'وrestic وBackblaze B2، تشرح قاعدة ثلاثة اثنان واحد.',
        ),
        language: 'ar-SA',
      );
      expect(card.summary, startsWith('حلقة'));
    });

    test('a Latin-script language answered in Arabic fails; one too short '
        'to tell passes', () {
      expect(
        () =>
            checkWrittenIn('حلقة عن النسخ الاحتياطي في المختبر المنزلي', 'fr'),
        throwsA(isA<AiFailure>()),
      );
      checkWrittenIn('TrueNAS', 'ar');
    });
  });

  test('shown as plain text: hidden characters and markdown emphasis go', () {
    final card = read(
      cardAnswer(
        summary: '**Backups** that\u202E work\u200B, __tested__.',
        tags: [
          '#Backups',
          'backups',
          'a tag far longer than any tag',
          '',
          'NAS',
          'RAID',
          'restic',
          'TrueNAS',
          'sixth',
        ],
      ),
    );
    expect(card.summary, 'Backups that work, tested.');
    expect(card.tags, ['Backups', 'NAS', 'RAID', 'restic', 'TrueNAS']);
  });

  test('names written two ways are one mention; kinds outside the list are '
      '"other"', () {
    final card = read(
      cardAnswer(
        mentions: [
          {'name': 'Anti-Gravity', 'kind': 'tool', 'at': '0:00'},
          {'name': 'AntiGravity', 'kind': 'tool', 'at': '1:14'},
          {'name': 'antigravity', 'kind': 'tool'},
          {'name': 'Syncthing', 'kind': 'gadget', 'at': '4:16'},
        ],
        type: 'cooking show',
      ),
    );
    expect(
      [for (final m in card.mentions) m.name],
      ['Anti-Gravity', 'Syncthing'],
    );
    expect(card.mentions.last.kind, MentionKind.other);
    expect(card.mentions.first.at, Duration.zero);
    expect(card.clipKind, ClipKind.other);
  });

  test('no card in the answer is a malformed answer', () {
    for (final answer in [
      'Sorry, I cannot help with that.',
      jsonEncode({'points': []}),
      jsonEncode(cardAnswer(summary: '  \u200B ')),
    ]) {
      expect(
        () => readCard(
          answer,
          paragraphs: pack.paragraphs,
          sent: sent,
          duration: t.segments.last.end,
          basis: basis,
          language: 'en',
        ),
        throwsA(isA<AiFailure>()),
        reason: answer,
      );
    }
  });

  test('a small model wrapping its JSON in a code fence is still read', () {
    final card = readCard(
      '```json\n${jsonEncode(cardAnswer())}\n```',
      paragraphs: pack.paragraphs,
      sent: sent,
      duration: t.segments.last.end,
      basis: basis,
      language: 'en',
    );
    expect(card.points, hasLength(1));
  });

  test('a card read back from its file is the card that was saved; a part '
      'a newer app wrote that this one cannot read is left out', () {
    final card = read(
      cardAnswer(
        chapters: [
          {'at': '0:00', 'title': 'Start'},
        ],
        mentions: [
          {'name': 'restic', 'kind': 'tool', 'at': '1:52', 'url': 'restic.net'},
        ],
      ),
    );
    final back = ClipCard.fromJson(
      jsonDecode(jsonEncode(card.toJson())) as Map<String, Object?>,
    )!;
    expect(back.toJson(), card.toJson());
    final newer = card.toJson()
      ..['points'] = [
        {'at': 'later', 'text': 'x'},
        {'at': 3, 'text': 'kept'},
      ]
      ..['type'] = 'hologram';
    final read2 = ClipCard.fromJson(newer)!;
    expect(read2.points.single.text, 'kept');
    expect(read2.clipKind, ClipKind.other);
    expect(ClipCard.fromJson(const {'summary': 'no basis'}), isNull);
  });

  test('the instructions say what the app checks, and a stricter provider '
      'gets the shape every field required', () {
    final rules = cardInstructions(
      language: 'Arabic',
      length: CardLength.short,
    );
    expect(rules, contains('in Arabic'));
    expect(rules, contains('at most 2 sentences'));
    expect(rules, contains('Never make up an address'));
    final props = cardSchema['properties']! as Map;
    expect(cardSchema['required'], props.keys.toList());
    final mention =
        ((props['mentions']! as Map)['items']! as Map)['required'] as List;
    expect(mention, containsAll(['name', 'kind', 'at', 'url']));
    expect(languageName('ar-SA'), 'Arabic');
    expect(languageName('tlh'), 'tlh');
  });

  test("Ollama stopping a model that loops is a failed answer, tried once "
      "more, not a program that is down", () async {
    final transport = FakeTransport([
      reply(500, {
        'error': {
          'message': 'prediction aborted, token repeat limit reached',
          'type': 'api_error',
        },
      }),
    ]);
    final e = AiTemplates.ollama.endpoint(address: 'http://192.168.2.87:11434');
    final f = await failureOf(
      () => AiProvider(
        e,
        transport: transport,
      ).complete(const AiRequest(model: 'gemma3:4b', user: 'x')),
    );
    expect(f.kind, AiFailureKind.malformed);
    expect(f.kind.retries, 1);
  });
}
