import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/offline.dart' show Transcript;
import 'package:test/test.dart';

import 'support/provider_fixture.dart';

const _why = 'https://www.youtube.com/watch?v=lesson00001';
const _hardware = 'https://www.youtube.com/watch?v=lesson00002';
const _vlan = 'https://www.youtube.com/watch?v=lesson00005';

ClipCard _card(String summary, List<(int, String)> points) => ClipCard(
  summary: summary,
  points: [for (final (s, t) in points) (at: Duration(seconds: s), text: t)],
  basis: const CardBasis(source: Transcript.captions, language: 'en'),
);

final _lessons = [
  CourseLesson(
    url: _why,
    title: 'Why a lab at home?',
    duration: const Duration(minutes: 18, seconds: 4),
    card: _card(
      'What is worth running yourself, and what to leave to the cloud. '
      'Three reasons follow.',
      [
        (130, 'Three reasons'),
        (580, 'Not worth it: email'),
        (700, 'Cost'),
        (800, 'More'),
      ],
    ),
  ),
  CourseLesson(
    url: _hardware,
    title: 'Choosing the hardware',
    card: _card('A small used desktop is enough to start.', [
      (255, 'Memory before processor'),
    ]),
  ),
  const CourseLesson(url: _vlan, title: 'Networking: VLANs without pain'),
];

AiHttpResponse _guide(List<Map<String, Object?>> sections) => reply(200, {
  'id': 'chat-1',
  'object': 'chat.completion',
  'model': 'deepseek-flash',
  'choices': [
    {
      'index': 0,
      'message': {
        'role': 'assistant',
        'content': jsonEncode({'sections': sections}),
      },
      'finish_reason': 'stop',
    },
  ],
  'usage': {'prompt_tokens': 2400, 'completion_tokens': 600},
});

void main() {
  test('the index takes each lesson\'s first sentence and its first key '
      'moments; a lesson with no summary is listed as such', () {
    final index = courseIndex(_lessons);
    expect(index.map((e) => e.number), [1, 2, 3]);
    expect(
      index.first.covers,
      'What is worth running yourself, and what to leave to the cloud.',
    );
    expect(index.first.points, hasLength(courseIndexPoints));
    expect(index.last.summarised, isFalse);
    expect(index.last.points, isEmpty);
  });

  test('**the guard**: a guide is out of date once a lesson is summarised '
      'after it, or one it was written from leaves the course', () {
    final guide = CourseGuide(
      sections: const [CourseSection(text: 'x')],
      lessons: const [_why, _hardware],
    );
    expect(guide.staleFor(_lessons), isFalse);
    final summarisedSince = [
      ..._lessons.take(2),
      CourseLesson(url: _vlan, title: 'VLANs', card: _card('VLANs.', [])),
    ];
    expect(guide.staleFor(summarisedSince), isTrue);
    expect(guide.staleFor(_lessons.take(1).toList()), isTrue);
  });

  test('**the guard**: every guide kind is one the store keeps', () {
    for (final t in CourseTemplate.values) {
      expect(
        () => ArtifactId(t.kind, courseKey(listId: 'l1'), 'en'),
        returnsNormally,
      );
      expect(CourseTemplate.ofKind(t.kind), t);
    }
  });

  test('a guide survives the store as it was written', () {
    const guide = CourseGuide(
      sections: [
        CourseSection(
          title: 'Why at home',
          text: 'Privacy and learning.',
          cites: [(lesson: 1, at: Duration(seconds: 130))],
        ),
      ],
      lessons: [_why],
    );
    final back = CourseGuide.fromJson(
      jsonDecode(jsonEncode(guide.toJson())) as Map<String, Object?>,
    )!;
    expect(back.sections.single.title, 'Why at home');
    expect(back.sections.single.cites.single, (
      lesson: 1,
      at: const Duration(seconds: 130),
    ));
    expect(back.lessons, [_why]);
  });

  group('the writer', () {
    late Directory dir;
    late AiLedger ledger;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('course');
      ledger = AiLedger(File('${dir.path}/ledger.json'));
    });
    tearDown(() => dir.delete(recursive: true));

    CourseWriter writer(List<AiHttpResponse> replies, FakeTransport fake) {
      final e = AiTemplates.deepSeek.endpoint();
      return CourseWriter(
        provider: AiProvider(
          e,
          key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
          transport: fake,
        ),
        model: 'deepseek-flash',
        ledger: ledger,
      );
    }

    test('**the guard**: it sends the summaries, never a text, and keeps '
        'only moments the summaries named, in lessons that have one', () async {
      final fake = FakeTransport([
        _guide([
          {
            'title': 'Why at home',
            'text': 'Privacy, learning and cost.',
            'evidence': [
              {'lesson': 1, 'at': 130},
              {'lesson': 1, 'at': 131},
              {'lesson': 3, 'at': 10},
              {'lesson': 9, 'at': 130},
            ],
          },
          {
            'title': null,
            'text': 'Start small.',
            'evidence': [
              {'lesson': 2, 'at': 255},
            ],
          },
          {'title': 'Empty', 'text': '', 'evidence': <Object>[]},
        ]),
      ]);
      final (guide, _) = await writer(
        [],
        fake,
      ).write(CourseTemplate.studyGuide, _lessons);
      final sent = fake.sent.single.body!;
      expect(sent, contains('A small used desktop is enough'));
      expect(sent, contains('(no summary)'));
      expect(guide.sections, hasLength(2));
      expect(guide.sections.first.cites, [
        (lesson: 1, at: const Duration(seconds: 130)),
      ]);
      expect(guide.sections.last.title, isNull);
      expect(guide.lessons, [_why, _hardware]);
      expect((await ledger.sent()).single.task, 'summary');
    });

    test('a reply that is not the guide fails as malformed, and is '
        'counted', () async {
      final fake = FakeTransport([
        _guide(const []),
        reply(200, {
          'id': 'chat-2',
          'object': 'chat.completion',
          'model': 'deepseek-flash',
          'choices': [
            {
              'index': 0,
              'message': {'role': 'assistant', 'content': 'Sure! Here it is'},
              'finish_reason': 'stop',
            },
          ],
          'usage': {'prompt_tokens': 10, 'completion_tokens': 5},
        }),
      ]);
      final w = writer([], fake);
      for (var i = 0; i < 2; i++) {
        await expectLater(
          w.write(CourseTemplate.faq, _lessons),
          throwsA(
            isA<AiFailure>().having(
              (f) => f.kind,
              'kind',
              AiFailureKind.malformed,
            ),
          ),
        );
      }
    });

    test('its estimate counts the instructions and the summaries', () {
      final w = writer([], FakeTransport([]));
      final e = w.estimate(CourseTemplate.brief, _lessons);
      expect(e.input, greaterThan(100));
      expect(e.output, greaterThan(0));
    });
  });

  test('**the guard**: the Markdown links every moment to its second in '
      'its lesson', () {
    String clock(Duration d) =>
        '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    final words = (
      cite: (int lesson, String at) => 'Lesson $lesson · $at',
      noSummary: 'No summary',
      footer: ['Gathered from the lessons\' summaries'],
    );
    final index = courseIndexMarkdown(
      title: 'Home lab basics',
      meta: '3 lessons',
      entries: courseIndex(_lessons),
      clock: clock,
      words: words,
    );
    expect(index, contains('[2:10]($_why&t=130s) Three reasons'));
    expect(index, contains('_No summary_'));
    final guide = courseGuideMarkdown(
      title: 'Home lab basics',
      heading: 'Study guide',
      guide: const CourseGuide(
        sections: [
          CourseSection(
            title: 'Start small',
            text: 'A used desktop is enough.',
            cites: [(lesson: 2, at: Duration(seconds: 255))],
          ),
        ],
        lessons: [_hardware],
      ),
      lessons: _lessons,
      clock: clock,
      words: words,
    );
    expect(guide, contains('### Start small'));
    expect(guide, contains('[Lesson 2 · 4:15]($_hardware&t=255s)'));
  });

  group('blocks and Anki', () {
    String clock(Duration d) =>
        '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    final words = (
      cite: (int lesson, String at) => 'Lesson $lesson · $at',
      noSummary: 'No summary',
      footer: const <String>[],
    );

    test('the index blocks carry each lesson, what it covers and its '
        'moments as links', () {
      final blocks = courseIndexBlocks(
        entries: courseIndex(_lessons),
        clock: clock,
        words: words,
      );
      expect(blocks.first.heading, '1. Why a lab at home?');
      expect(blocks.first.links.first, (
        label: '2:10  Three reasons',
        url: '$_why&t=130s',
      ));
      expect(blocks.last.text, 'No summary');
    });

    test('**the guard**: the Anki file is one card a line, tabs and line '
        'breaks inside a card flattened and markup escaped, the moment a '
        'link on the back', () {
      const cards = CourseGuide(
        sections: [
          CourseSection(
            title: 'Why\tat <home>?',
            text: 'Privacy\nand learning & cost.',
            cites: [(lesson: 1, at: Duration(seconds: 130))],
          ),
          CourseSection(title: 'What first?', text: 'Memory.'),
        ],
        lessons: [_why],
      );
      final text = courseAnkiText(
        cards: cards,
        lessons: _lessons,
        clock: clock,
        words: words,
      );
      final lines = text.trimRight().split('\n');
      expect(lines.take(3), [
        '#separator:tab',
        '#html:true',
        '#columns:Front\tBack',
      ]);
      expect(lines, hasLength(5));
      expect(
        lines[3],
        'Why at &lt;home&gt;?\tPrivacy and learning &amp; cost.'
        '<br><a href="$_why&t=130s">Lesson 1 · 2:10</a>',
      );
      expect(lines[4].split('\t'), ['What first?', 'Memory.']);
    });

    test('the cards template is kept and travels like the guides', () {
      expect(CourseTemplate.ofKind('coursecards'), CourseTemplate.cards);
      expect(SyncResults.kinds, contains('coursecards'));
      expect(
        courseInstructions(CourseTemplate.cards, language: 'English'),
        contains('review cards'),
      );
    });
  });

  test('**the guard**: a list of lessons reads as a course; a list of '
      'songs, or one with a single spoken clip, does not', () {
    CourseClip video(bool spoken) => (audio: false, spoken: spoken);
    const song = (audio: true, spoken: false);
    expect(courseLikely([video(true), video(true), video(false)]), isTrue);
    expect(courseLikely([song, song, song, song]), isFalse);
    expect(courseLikely([video(true), video(false), video(false)]), isFalse);
    // Spoken enough, but mostly sound: songs with a podcast or two.
    expect(courseLikely([video(true), video(true), song, song, song]), isFalse);
  });
}
