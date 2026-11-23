import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

import 'support/card_fixture.dart';
import 'support/provider_fixture.dart';

const _url = 'https://youtu.be/talk';

/// Translates whatever lines it is sent, as "AR" before the line, numbered as
/// asked; a part longer than [driftOver] lines comes back one line short,
/// as a model off the numbering does.
final class _Echo implements AiTransport {
  _Echo({this.driftOver, this.failOn});

  final int? driftOver;

  /// The request (from 1) answered with a server error.
  final int? failOn;
  final sent = <String>[];

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    final body = jsonDecode(request.body!) as Map<String, Object?>;
    final user = ((body['messages'] as List).last as Map)['content'] as String;
    sent.add(user);
    if (failOn == sent.length) return reply(503, {'error': 'busy'});
    final inside = user.substring(user.indexOf('<lines>'));
    final lines = [
      for (final m in RegExp(
        r'^(\d+)\. (.*)$',
        multiLine: true,
      ).allMatches(inside))
        {'n': int.parse(m.group(1)!), 't': 'AR ${m.group(2)}'},
    ];
    if (driftOver case final over? when lines.length > over) {
      lines.removeLast();
    }
    return chatAnswer({'lines': lines});
  }
}

Transcript _talk(int lines, {String language = 'en'}) => Transcript(
  canonicalUrl: _url,
  language: language,
  source: Transcript.captions,
  fetchedAt: DateTime.utc(2026, 11, 20),
  segments: [
    for (var i = 0; i < lines; i++)
      TranscriptSegment(
        start: Duration(seconds: i * 4),
        end: Duration(seconds: i * 4 + 3),
        text: 'Line number $i of the talk',
      ),
  ],
);

void main() {
  late TranscriptStore store;
  setUp(() {
    store = TranscriptStore(Directory.systemTemp.createTempSync('mtf_tr'));
  });

  TranscriptTranslator translator(
    AiTransport transport, {
    int? contextTokens,
    AiSendRules rules = AiSendRules.open,
  }) {
    final e = AiTemplates.deepSeek.endpoint();
    return TranscriptTranslator(
      provider: AiProvider(
        e,
        key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
        transport: transport,
        rules: () async => rules,
      ),
      model: 'deepseek-flash',
      store: store,
      contextTokens: contextTokens,
    );
  }

  const clip = AiClipRef(canonicalUrl: _url);

  test('every line translated in one request, each kept at its moment, '
      'marked as a translation from its language and model', () async {
    final echo = _Echo();
    final t = await translator(echo).translate(
      clip: clip,
      title: 'Backups you can restore',
      source: _talk(6),
      to: 'ar',
    );
    expect(echo.sent, hasLength(1));
    expect(echo.sent.single, contains('Video title: Backups you can restore'));
    expect(t.language, 'ar');
    expect(t.source, Transcript.translation);
    expect(t.from, 'en');
    expect(t.model, 'deepseek-flash');
    expect(t.machineMade, isTrue);
    expect(t.segments, hasLength(6));
    expect(t.segments[3].text, 'AR Line number 3 of the talk');
    expect(t.segments[3].start, const Duration(seconds: 12));
    expect(t.segments[3].end, const Duration(seconds: 15));
  });

  test('**the guard**: an answer off the numbering is refused and its part '
      'asked again in halves, so no line moves off its moment', () async {
    final echo = _Echo(driftOver: 10);
    final t = await translator(echo)
        .translate(clip: clip, title: 'Talk', source: _talk(16), to: 'ar');
    expect(echo.sent, hasLength(3), reason: 'all 16, then 8 and 8');
    for (final (i, s) in t.segments.indexed) {
      expect(s.text, 'AR Line number $i of the talk');
      expect(s.start, Duration(seconds: i * 4));
    }
  });

  test('a short answer is refused whole', () {
    expect(
      () => readTranslatedLines(
        jsonEncode({
          'lines': [
            {'n': 1, 't': 'a'},
            {'n': 3, 't': 'c'},
          ],
        }),
        first: 1,
        count: 3,
      ),
      throwsA(
        isA<AiFailure>().having((f) => f.kind, 'kind', AiFailureKind.malformed),
      ),
    );
  });

  test('**the guard**: a run cut short keeps what it did, never shown as a '
      'transcript, and the next run sends only the rest', () async {
    // A small context: the talk goes in several parts.
    final first = _Echo(failOn: 2);
    final f = await failureOf(
      () => translator(
        first,
        contextTokens: 1100,
      ).translate(clip: clip, title: 'Talk', source: _talk(60), to: 'ar'),
    );
    expect(f.kind, isNot(AiFailureKind.malformed));
    expect(await store.readAll().toList(), isEmpty);
    final kept = (await store.readPart(_url, 'ar'))!.segments.length;
    expect(kept, greaterThan(0));

    final again = translator(_Echo(), contextTokens: 1100);
    final estimate = await again.estimate(_talk(60), 'ar');
    expect(estimate.done, kept);
    final second = _Echo();
    final t = await translator(
      second,
      contextTokens: 1100,
    ).translate(clip: clip, title: 'Talk', source: _talk(60), to: 'ar');
    expect(second.sent.first, contains('${kept + 1}. Line number $kept'));
    expect(second.sent.join(), isNot(contains('1. Line number 0 ')));
    expect(t.segments, hasLength(60));
    expect(t.segments.last.text, 'AR Line number 59 of the talk');
    expect(await store.readPart(_url, 'ar'), isNull);
  });

  test('a part kept from a text that changed since is not resumed', () async {
    await store.writePart(
      Transcript(
        canonicalUrl: _url,
        language: 'ar',
        source: Transcript.translation,
        fetchedAt: DateTime.utc(2026, 11, 21),
        from: 'en',
        segments: const [
          TranscriptSegment(
            start: Duration(seconds: 1),
            end: Duration(seconds: 2),
            text: 'old',
          ),
        ],
      ),
    );
    final echo = _Echo();
    final t = await translator(echo)
        .translate(clip: clip, title: 'Talk', source: _talk(3), to: 'ar');
    expect(t.segments.first.text, 'AR Line number 0 of the talk');
  });

  test('**the guard**: a private clip is not sent outside the home', () async {
    final echo = _Echo();
    final f = await failureOf(
      () =>
          translator(
            echo,
            rules: const AiSendRules(
              private: PrivateList(folders: {'Private'}),
            ),
          ).translate(
            clip: const AiClipRef(canonicalUrl: _url, folder: 'Private'),
            title: 'Talk',
            source: _talk(3),
            to: 'ar',
          ),
    );
    expect(f.kind, AiFailureKind.blockedBySetting);
    expect(echo.sent, isEmpty);
  });

  test('never into the language it is in', () {
    expect(
      () => translator(_Echo()).translate(
        clip: clip,
        title: 'Talk',
        source: _talk(3, language: 'ar'),
        to: 'ar',
      ),
      throwsArgumentError,
    );
  });

  test('the user\'s terms are sent as words never to translate', () async {
    final echo = _Echo();
    final tr = translator(echo);
    await tr.translate(
      clip: clip,
      title: 'Talk',
      source: _talk(2),
      to: 'ar',
      terms: const ['RAG', 'Transformer'],
    );
    expect(
      translateInstructions(
        language: 'Arabic',
        from: 'English',
        terms: const ['RAG', 'Transformer'],
      ),
      contains(
        'Never translate these terms; write them as they are: RAG, '
        'Transformer.',
      ),
    );
  });

  test('the estimate counts every part, and a long talk on a small context '
      'takes more of them', () async {
    final wide = await translator(_Echo()).estimate(_talk(60), 'ar');
    final small = await translator(
      _Echo(),
      contextTokens: 1100,
    ).estimate(_talk(60), 'ar');
    expect(wide.parts, 1);
    expect(small.parts, greaterThan(2));
    expect(small.tokens, greaterThan(wide.tokens));
    expect(wide.done, 0);
  });
}
