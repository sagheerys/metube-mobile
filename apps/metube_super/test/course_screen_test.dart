import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/card_data.dart';
import 'package:metube_super/features/ai/course_data.dart';
import 'package:metube_super/features/ai/course_entry.dart';
import 'package:metube_super/features/ai/course_pdf.dart';
import 'package:metube_super/features/reading/reading_pdf.dart';
import 'package:metube_super/features/ai/course_row.dart';
import 'package:metube_super/features/ai/course_screen.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/playlists/playlists_providers.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show PlaylistItem;
import 'package:mt_transcripts/mt_transcripts.dart'
    show Transcript, TranscriptIndex;
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _why = 'https://www.youtube.com/watch?v=lesson00001';
const _hardware = 'https://www.youtube.com/watch?v=lesson00002';
const _vlan = 'https://www.youtube.com/watch?v=lesson00005';

ClipCard _card(String summary, List<(int, String)> points) => ClipCard(
  summary: summary,
  points: [for (final (s, t) in points) (at: Duration(seconds: s), text: t)],
  basis: const CardBasis(source: Transcript.captions, language: 'en'),
);

LibraryItem _item(String url, String title) => LibraryItem(
  canonicalUrl: url,
  title: title,
  onServer: true,
  serverFilename: 'Courses/$title.mp4',
);

CourseView _view({bool vlanSummarised = false}) => CourseView(
  name: 'Home lab basics',
  key: courseKey(listId: 'basics'),
  lessons: [
    CourseLesson(
      url: _why,
      title: 'Why a lab at home?',
      duration: const Duration(minutes: 18),
      card: _card('What is worth running yourself. More follows.', [
        (130, 'Three reasons'),
      ]),
    ),
    CourseLesson(
      url: _hardware,
      title: 'Choosing the hardware',
      duration: const Duration(minutes: 31),
      card: _card('A small used desktop is enough to start.', [
        (255, 'Memory before processor'),
      ]),
    ),
    CourseLesson(
      url: _vlan,
      title: 'Networking: VLANs without pain',
      card: vlanSummarised ? _card('VLANs, simply.', [(60, 'Tags')]) : null,
    ),
  ],
  items: [
    _item(_why, 'Why a lab at home?'),
    _item(_hardware, 'Choosing the hardware'),
    _item(_vlan, 'Networking'),
  ],
  private: const {},
);

/// Hands back the replies it was given, in order.
final class _Script implements AiTransport {
  _Script(this.replies);

  final List<AiHttpResponse> replies;
  var sent = 0;

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent++;
    return replies.removeAt(0);
  }
}

AiHttpResponse _guide() => AiHttpResponse(
  status: 200,
  contentType: 'application/json',
  body: jsonEncode({
    'id': 'chat-1',
    'object': 'chat.completion',
    'model': 'deepseek-flash',
    'choices': [
      {
        'index': 0,
        'message': {
          'role': 'assistant',
          'content': jsonEncode({
            'sections': [
              {
                'title': 'Start small',
                'text': 'A used desktop is enough, and memory comes first.',
                'evidence': [
                  {'lesson': 2, 'at': 255},
                ],
              },
            ],
          }),
        },
        'finish_reason': 'stop',
      },
    ],
    'usage': {'prompt_tokens': 2000, 'completion_tokens': 300},
  }),
);

AiHttpResponse _cards() => AiHttpResponse(
  status: 200,
  contentType: 'application/json',
  body: jsonEncode({
    'id': 'chat-2',
    'object': 'chat.completion',
    'model': 'deepseek-flash',
    'choices': [
      {
        'index': 0,
        'message': {
          'role': 'assistant',
          'content': jsonEncode({
            'sections': [
              {
                'title': 'What comes before the processor?',
                'text': 'Memory.',
                'evidence': [
                  {'lesson': 2, 'at': 255},
                ],
              },
              {
                'title': 'Why run a lab at home?',
                'text': 'Privacy and learning.',
                'evidence': [
                  {'lesson': 1, 'at': 130},
                ],
              },
            ],
          }),
        },
        'finish_reason': 'stop',
      },
    ],
    'usage': {'prompt_tokens': 2000, 'completion_tokens': 200},
  }),
);

void main() {
  late Directory dir;
  late ArtifactStore store;
  late _Script script;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('course_page');
    store = ArtifactStore(Directory('${dir.path}${Platform.pathSeparator}r'));
    script = _Script([]);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Widget host(CourseView view, {bool provider = true}) {
    final e = AiTemplates.deepSeek.endpoint();
    final settings = AiProviderSettings(
      templateId: 'deepseek',
      address: AiTemplates.deepSeek.address,
      addedAt: DateTime(2026, 11, 30),
    );
    return ProviderScope(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        courseViewProvider('basics').overrideWith((ref) async => view),
        aiArtifactStoreProvider.overrideWithValue(store),
        cardLanguageProvider.overrideWithValue('en'),
        cardProviderProvider.overrideWithValue(
          provider ? CardProvider(settings, 'deepseek-flash') : null,
        ),
        courseWriterMakerProvider.overrideWithValue(
          () async => CourseWriter(
            provider: AiProvider(
              e,
              key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
              transport: script,
            ),
            model: 'deepseek-flash',
          ),
        ),
      ],
      child: MaterialApp(
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: const CourseScreen(listId: 'basics'),
      ),
    );
  }

  /// Lets the store's real files be read and written: the spinner turns
  /// until they are, which pumpAndSettle alone would wait on for ever.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
      if (i >= 20 && find.byType(MTSpinner).evaluate().isEmpty) break;
    }
    await tester.pumpAndSettle();
  }

  testWidgets('**the guard**: the index lists every lesson in order, what '
      'each covers and its moments; the one without a summary says so, and '
      'the page says where it is summarised', (tester) async {
    await tester.pumpWidget(host(_view()));
    await settle(tester);
    expect(find.text('Course summary'), findsOneWidget);
    expect(find.text('What is worth running yourself.'), findsOneWidget);
    expect(find.text('No summary'), findsOneWidget);
    expect(find.textContaining('1 lesson has no summary'), findsOneWidget);
    expect(find.textContaining('on the computer'), findsOneWidget);
    expect(find.text('Three reasons'), findsOneWidget);
    expect(find.textContaining('nothing is sent'), findsOneWidget);
    expect(script.sent, 0);
  });

  testWidgets('**the guard**: a guide says what it costs before anything '
      'is sent, and once written shows its parts with lesson moments and '
      'what wrote it', (tester) async {
    script = _Script([_guide()]);
    await tester.pumpWidget(host(_view()));
    await settle(tester);
    await tester.tap(find.text('Study guide'));
    await settle(tester);
    expect(find.text('The study guide is not written yet'), findsOneWidget);
    expect(find.textContaining('thousand tokens with'), findsOneWidget);
    expect(script.sent, 0);

    await tester.tap(find.text('Write it'));
    await settle(tester);
    expect(script.sent, 1);
    expect(find.text('Start small'), findsOneWidget);
    expect(find.text('Lesson 2 · 4:15'), findsOneWidget);
    expect(find.textContaining('AI-generated'), findsOneWidget);
    expect(find.text('Write again'), findsOneWidget);
    final kept = await tester.runAsync(
      () => store.read(
        ArtifactId(
          CourseTemplate.studyGuide.kind,
          courseKey(listId: 'basics'),
          'en',
        ),
      ),
    );
    expect(kept, isNotNull);
  });

  testWidgets('**the guard**: a guide written before a lesson was '
      'summarised says it is out of date and offers to update it', (
    tester,
  ) async {
    await tester.runAsync(
      () => store.write(
        Artifact(
          id: ArtifactId(
            CourseTemplate.faq.kind,
            courseKey(listId: 'basics'),
            'en',
          ),
          model: 'deepseek-flash',
          createdAt: DateTime(2026, 11, 29),
          data: const CourseGuide(
            sections: [CourseSection(title: 'Why?', text: 'Privacy.')],
            lessons: [_why, _hardware],
          ).toJson(),
        ),
      ),
    );
    await tester.pumpWidget(host(_view(vlanSummarised: true)));
    await settle(tester);
    await tester.tap(find.text('FAQ'));
    await settle(tester);
    expect(find.text('Why?'), findsOneWidget);
    expect(find.textContaining('added or summarised after'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
  });

  testWidgets('**the guard**: review cards keep each answer hidden until '
      'asked for, with its lesson moment', (tester) async {
    script = _Script([_cards()]);
    await tester.pumpWidget(host(_view()));
    await settle(tester);
    await tester.tap(find.text('Review cards'));
    await settle(tester);
    expect(find.text('The review cards are not written yet'), findsOneWidget);
    await tester.tap(find.text('Write it'));
    await settle(tester);
    expect(find.text('2 cards'), findsOneWidget);
    expect(find.text('What comes before the processor?'), findsOneWidget);
    expect(find.text('Memory.'), findsNothing);
    await tester.tap(find.text('Show the answer').first);
    await tester.pumpAndSettle();
    expect(find.text('Memory.'), findsOneWidget);
    expect(find.text('Lesson 2 · 4:15'), findsOneWidget);
    expect(find.text('Hide the answer'), findsOneWidget);
  });

  testWidgets('**the guard**: the course PDF is a real document, in '
      'either direction', (tester) async {
    for (final direction in TextDirection.values) {
      final bytes = await tester.runAsync(
        () async => coursePdfOf(
          fonts: await loadReadingFonts(),
          title: 'ملخص الدورة · Home lab basics',
          meta: '3 lessons',
          blocks: const [
            CourseBlock(
              heading: '1. Why a lab at home?',
              text: 'What is worth running yourself.',
              links: [(label: '2:10  Three reasons', url: '$_why&t=130s')],
            ),
          ],
          footer: const ['Gathered from the summaries'],
          fallback: direction,
        ),
      );
      expect(String.fromCharCodes(bytes!.take(4)), '%PDF');
    }
  });

  testWidgets('without a provider, a guide says how to get one instead of '
      'offering to write', (tester) async {
    await tester.pumpWidget(host(_view(), provider: false));
    await settle(tester);
    await tester.tap(find.text('Brief'));
    await settle(tester);
    expect(find.textContaining('needs a provider'), findsOneWidget);
    expect(find.text('Write it'), findsNothing);
  });

  testWidgets('a course with no summaries says why, and where they are made', (
    tester,
  ) async {
    final bare = CourseView(
      name: 'Bare',
      key: courseKey(listId: 'basics'),
      lessons: const [CourseLesson(url: _vlan, title: 'VLANs')],
      items: [_item(_vlan, 'VLANs')],
      private: const {},
    );
    await tester.pumpWidget(host(bare));
    await settle(tester);
    expect(find.text('No summaries for these lessons yet'), findsOneWidget);
  });

  LibraryItem song(String id) => LibraryItem(
    canonicalUrl: 'https://www.youtube.com/watch?v=$id',
    title: 'Song $id',
    onServer: true,
    isAudio: true,
  );
  final lessons = [
    _item(_why, 'Why a lab at home?'),
    _item(_hardware, 'Choosing the hardware'),
    _item(_vlan, 'Networking'),
  ];
  final songs = [song('song0000001'), song('song0000002'), song('song0000003')];

  Future<void> entry(
    WidgetTester tester, {
    required List<LibraryItem> clips,
    Set<String> cards = const {},
    bool provider = true,
    bool? choice,
  }) async {
    final settings = AiProviderSettings(
      templateId: 'deepseek',
      address: AiTemplates.deepSeek.address,
      addedAt: DateTime(2026, 11, 30),
    );
    final kv = MemoryKeyValueStore();
    if (choice != null) {
      await kv.setBool(
        'ai_course_shown_${courseKey(listId: 'basics')}',
        choice,
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(kv),
          cardUrlsProvider.overrideWith((ref) async => cards),
          transcriptIndexProvider.overrideWith(
            (ref) async => TranscriptIndex(),
          ),
          libraryItemsProvider.overrideWith((ref) async => clips),
          playlistViewProvider('basics').overrideWith(
            (ref) async => PlaylistView(
              items: [
                for (final c in clips)
                  PlaylistItem(canonicalUrl: c.canonicalUrl, title: c.title),
              ],
              missing: const {},
            ),
          ),
          cardProviderProvider.overrideWithValue(
            provider ? CardProvider(settings, 'deepseek-flash') : null,
          ),
        ],
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                CourseRow(
                  listId: 'basics',
                  urls: [for (final c in clips) c.canonicalUrl],
                ),
                const CourseEntryTile(listId: 'basics'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('**the guard**: a list of lessons with summaries shows the '
      'entry, and its actions offer to hide it', (tester) async {
    await entry(tester, clips: lessons, cards: {_why, _hardware});
    expect(find.text('Course summary'), findsOneWidget);
    expect(find.text('Hide course summary'), findsOneWidget);
  });

  testWidgets('**the guard**: a list of songs never shows it, and its '
      'actions offer to show it', (tester) async {
    await entry(tester, clips: songs);
    expect(find.text('Course summary'), findsNothing);
    expect(find.text('Show course summary'), findsOneWidget);
  });

  testWidgets('**the guard**: what the user chose wins: songs shown', (
    tester,
  ) async {
    await entry(tester, clips: songs, choice: true);
    expect(find.text('Course summary'), findsOneWidget);
  });

  testWidgets('**the guard**: what the user chose wins: lessons hidden, and '
      'a tap in the actions brings them back', (tester) async {
    await entry(
      tester,
      clips: lessons,
      cards: {_why, _hardware},
      choice: false,
    );
    expect(find.text('Course summary'), findsNothing);
    await tester.tap(find.text('Show course summary'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Course summary'), findsOneWidget);
  });

  testWidgets('**the guard**: moving to a written guide shows it at once, '
      'never "not written yet" for a moment', (tester) async {
    await tester.runAsync(
      () => store.write(
        Artifact(
          id: ArtifactId(
            CourseTemplate.faq.kind,
            courseKey(listId: 'basics'),
            'en',
          ),
          model: 'deepseek-flash',
          createdAt: DateTime(2026, 11, 29),
          data: const CourseGuide(
            sections: [CourseSection(title: 'Why?', text: 'Privacy.')],
            lessons: [_why, _hardware],
          ).toJson(),
        ),
      ),
    );
    await tester.pumpWidget(host(_view()));
    await settle(tester);
    await tester.tap(find.text('FAQ'));
    await tester.pump();
    expect(find.text('The FAQ is not written yet'), findsNothing);
    expect(find.text('Why?'), findsOneWidget);
  });

  testWidgets('the page fits every window, text size and language', (
    tester,
  ) async {
    await expectNoOverflow(tester, () => host(_view()));
  });
}
