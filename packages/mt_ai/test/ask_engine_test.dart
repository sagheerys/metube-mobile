import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

const _backups = 'https://www.youtube.com/watch?v=backup12';
const _cables = 'https://www.youtube.com/watch?v=cables01';

/// Two clips' lines, each with its second, searched and read on the
/// device as an app's own source would.
final class _Library implements AskSource {
  final searched = <String>[];
  final read_ = <String>[];

  static const _lines = {
    _backups: [
      (42, 'Three copies, at least: one of them outside the house.'),
      (273, 'Why outside? Because fire and theft take both disks together.'),
      (860, 'Once a month I restore a random folder and compare it.'),
    ],
    _cables: [(665, 'Do not leave the backup disk in the server cabinet.')],
  };

  static String _title(String clip) =>
      clip == _backups ? 'Home Lab Hour 12' : 'Cabling the server cabinet';

  @override
  Future<List<AskExcerpt>> search(String query, {int limit = 6}) async {
    searched.add(query);
    // Words of four letters or more, as a real search skips the short.
    final words = [
      for (final w in query.toLowerCase().split(' '))
        if (w.length >= 4) w,
    ];
    return [
      for (final MapEntry(key: clip, value: lines) in _lines.entries)
        for (final (sec, text) in lines)
          if (words.any((w) => text.toLowerCase().contains(w)))
            AskExcerpt(clip: clip, title: _title(clip), atSec: sec, text: text),
    ].take(limit).toList();
  }

  @override
  Future<List<AskExcerpt>> read(String clip, int fromSec, int toSec) async {
    read_.add('$clip $fromSec-$toSec');
    return [
      for (final (sec, text) in _lines[clip] ?? const <(int, String)>[])
        if (sec >= fromSec && sec <= toSec)
          AskExcerpt(clip: clip, title: _title(clip), atSec: sec, text: text),
    ];
  }

  @override
  AiClipRef refOf(String clip) => AiClipRef(canonicalUrl: clip);
}

/// A step as DeepSeek answers it, counted at [input] and [output] tokens.
AiHttpResponse _step(
  Map<String, Object?> step, {
  int input = 900,
  int output = 120,
}) => reply(200, {
  'id': 'chat-1',
  'object': 'chat.completion',
  'model': 'deepseek-chat',
  'choices': [
    {
      'index': 0,
      'message': {
        'role': 'assistant',
        'content': jsonEncode({
          'action': null,
          'query': null,
          'clip': null,
          'from_sec': null,
          'to_sec': null,
          'answer': null,
          ...step,
        }),
      },
      'finish_reason': 'stop',
    },
  ],
  'usage': {
    'prompt_tokens': input,
    'completion_tokens': output,
    'total_tokens': input + output,
  },
});

void main() {
  late Directory dir;
  late AiLedger ledger;
  late _Library library;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ask');
    ledger = AiLedger(File('${dir.path}/ledger.json'));
    library = _Library();
  });
  tearDown(() => dir.delete(recursive: true));

  ({AskEngine engine, FakeTransport transport}) engine(
    List<AiHttpResponse> replies, {
    AskLimits limits = const AskLimits(),
  }) {
    final fake = FakeTransport(replies);
    final e = AiTemplates.deepSeek.endpoint();
    return (
      engine: AskEngine(
        provider: AiProvider(
          e,
          key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
          transport: fake,
        ),
        model: 'deepseek-chat',
        source: library,
        limits: limits,
        ledger: ledger,
      ),
      transport: fake,
    );
  }

  String userOf(AiHttpRequest r) =>
      (((jsonDecode(r.body!) as Map)['messages'] as List).last
              as Map)['content']
          as String;

  test('**the guard**: the library is searched and read on the device, and '
      'the answer cites only what was found, by clip and second', () async {
    final steps = <String>[];
    final m = engine([
      _step({'action': 'search', 'query': 'outside cabinet'}),
      _step({'action': 'read', 'clip': 'C2', 'from_sec': 600, 'to_sec': 700}),
      _step({
        'action': 'answer',
        'answer': [
          {
            'text': 'Outside the house, because fire takes both disks.',
            'evidence': [1, 2],
          },
          {
            'text': 'Not in the server cabinet itself.',
            'evidence': [3],
          },
          {'text': 'Encrypting the copy protects it.', 'evidence': <int>[]},
        ],
      }),
    ]);
    final a = await m.engine.ask(
      'Where should the third copy live?',
      onStep: (s, n) => steps.add('$n ${s.kind.name} ${s.query ?? s.atSec}'),
    );

    // The question itself is searched first, at no cost.
    expect(library.searched, [
      'Where should the third copy live?',
      'outside cabinet',
    ]);
    expect(library.read_, ['$_cables 600-700']);
    expect(steps, [
      '1 search Where should the third copy live?',
      '2 search outside cabinet',
      '3 read 600',
    ]);
    expect(a.steps, 3);
    expect(a.sentences.map((s) => s.citations), [
      [1, 2],
      [3],
      <int>[],
    ]);
    expect(a.sentences.last.fromModel, isTrue);
    expect(
      [for (final c in a.citations) (c.clip, c.atSec)],
      [(_backups, 42), (_backups, 273), (_cables, 665)],
    );
    expect(a.stop, AskStop.none);
    expect(a.tokens, 3 * 1020);
    expect((await ledger.sent()).map((s) => s.task), [
      'questions',
      'questions',
      'questions',
    ]);
    // What the clips say goes in as data, numbered for citing.
    final last = userOf(m.transport.sent.last);
    expect(last, contains('<excerpts>'));
    expect(last, contains('[3] C2 «Cabling the server cabinet» at 11:05'));
  });

  test('**the guard**: a citation of an excerpt the model was never shown '
      'is dropped, and its sentence reads as the model\'s own', () async {
    final m = engine([
      _step({'action': 'search', 'query': 'month'}),
      _step({
        'action': 'answer',
        'answer': [
          {
            'text': 'He restores a folder every month.',
            'evidence': [1, 9],
          },
          {
            'text': 'Most people test once a year.',
            'evidence': [7],
          },
        ],
      }),
    ]);
    final a = await m.engine.ask('How often does he test a restore?');
    expect(a.sentences.first.citations, [1]);
    expect(a.sentences.last.fromModel, isTrue);
    expect(a.citations.single.atSec, 860);
  });

  test('**the guard**: past the step limit the model may only answer, and '
      'the answer says the search was cut short', () async {
    final m = engine([
      for (var i = 0; i < 2; i++) _step({'action': 'search', 'query': 'disk'}),
      _step({
        'action': 'answer',
        'answer': [
          {
            'text': 'Not in the cabinet.',
            'evidence': [1],
          },
        ],
      }),
    ], limits: const AskLimits(steps: 3));
    final a = await m.engine.ask('Where does the disk go?');
    expect(a.steps, 3);
    expect(a.stop, AskStop.steps);
    final body = jsonDecode(m.transport.sent.last.body!) as Map;
    expect(userOf(m.transport.sent.last), contains('No steps are left'));
    expect(m.transport.sent, hasLength(3));
    expect(body['response_format'], {'type': 'json_object'});
  });

  test('**the guard**: "search on" goes on from what was found, with a '
      'fresh budget, and looks for nothing twice', () async {
    final first = engine([
      _step({'action': 'search', 'query': 'cabinet'}),
      _step({
        'action': 'answer',
        'answer': [
          {'text': 'Not found yet.', 'evidence': <int>[]},
        ],
      }),
    ], limits: const AskLimits(steps: 2));
    final stopped = await first.engine.ask('Where does the disk go?');
    expect(stopped.stop, AskStop.steps);
    expect(library.searched, ['Where does the disk go?', 'cabinet']);

    final on = engine([
      _step({
        'action': 'answer',
        'answer': [
          {
            'text': 'Not in the cabinet.',
            'evidence': [2],
          },
        ],
      }),
    ]);
    final a = await on.engine.ask(
      'Where does the disk go?',
      from: stopped.trail,
    );
    // No free search again, and excerpt 2 is the one found before.
    expect(library.searched, ['Where does the disk go?', 'cabinet']);
    expect(a.citations.single.atSec, 665);
    expect(userOf(on.transport.sent.single), contains('searched "cabinet"'));
  });

  test(
    'a token limit too small for another step asks for the answer now',
    () async {
      final m = engine([
        _step({
          'action': 'answer',
          'answer': [
            {'text': 'Nothing found yet.', 'evidence': <int>[]},
          ],
        }),
      ], limits: const AskLimits(tokens: 2000));
      final a = await m.engine.ask('Anything?');
      expect(a.stop, AskStop.tokens);
      expect(a.nothingFound, isTrue);
      expect(userOf(m.transport.sent.single), contains('No steps are left'));
    },
  );

  test('about one clip, it is named, read even before a search, and the '
      'earlier questions come along as data', () async {
    final steps = <AskStep>[];
    final m = engine([
      _step({'action': 'read', 'clip': 'C1', 'from_sec': 800, 'to_sec': 900}),
      _step({
        'action': 'answer',
        'answer': [
          {
            'text': 'Once a month.',
            'evidence': [3],
          },
        ],
      }),
    ]);
    final a = await m.engine.ask(
      'And how often?',
      clip: _backups,
      clipTitle: 'Home Lab Hour 12',
      earlier: const [AskTurn('What tool?', 'restic.')],
      onStep: (s, _) => steps.add(s),
    );
    expect(steps.single.clipTitle, 'Home Lab Hour 12');
    expect(a.citations.single.atSec, 860);
    final first = userOf(m.transport.sent.first);
    expect(first, startsWith('The clip: C1 «Home Lab Hour 12».'));
    // A short clip is read whole before the first request.
    expect(first, contains('[3] C1 «Home Lab Hour 12» at 14:20'));
    expect(library.read_.first, startsWith('$_backups 0-'));
    expect(first, contains('<earlier>\nQ: What tool?\nA: restic.'));
  });

  test('**the guard**: a provider that leaves the action out is still '
      'read: a phrase is a search, an answer in one string is an answer, '
      'its evidence beside it', () async {
    final m = engine([
      reply(200, {
        'id': 'chat-1',
        'object': 'chat.completion',
        'model': 'deepseek-chat',
        'choices': [
          {
            'index': 0,
            'message': {'role': 'assistant', 'content': '{"query": "cabinet"}'},
            'finish_reason': 'stop',
          },
        ],
        'usage': {'prompt_tokens': 10, 'completion_tokens': 5},
      }),
      reply(200, {
        'id': 'chat-2',
        'object': 'chat.completion',
        'model': 'deepseek-chat',
        'choices': [
          {
            'index': 0,
            'message': {
              'role': 'assistant',
              'content': '{"answer": "Not in the cabinet.", "evidence": [1]}',
            },
            'finish_reason': 'stop',
          },
        ],
        'usage': {'prompt_tokens': 10, 'completion_tokens': 5},
      }),
    ]);
    final a = await m.engine.ask('Where?');
    expect(library.searched, ['Where?', 'cabinet']);
    expect(a.sentences.single.text, 'Not in the cabinet.');
    expect(a.citations.single.atSec, 665);
  });

  test('a step that is not JSON fails as malformed, and is counted', () async {
    final m = engine([
      reply(200, {
        'id': 'chat-1',
        'object': 'chat.completion',
        'model': 'deepseek-chat',
        'choices': [
          {
            'index': 0,
            'message': {'role': 'assistant', 'content': 'I think it is fine.'},
            'finish_reason': 'stop',
          },
        ],
        'usage': {'prompt_tokens': 10, 'completion_tokens': 5},
      }),
    ]);
    final f = await failureOf(() => m.engine.ask('Anything?'));
    expect(f.kind, AiFailureKind.malformed);
    expect((await ledger.sent()).single.task, 'questions');
  });
}
