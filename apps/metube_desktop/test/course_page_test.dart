import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
import 'package:metube_desktop/data/ai/course_data.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/folders_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/course/course_export.dart';
import 'package:metube_desktop/features/course/course_button.dart';
import 'package:metube_desktop/features/course/course_page.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart'
    show Transcript, TranscriptIndex;
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/temp_dir.dart';

const _source = (listId: 'basics', folder: null);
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

/// Keeps what an export saves, by file name.
class _Folders extends NoFolders {
  final saved = <String, List<int>>{};

  @override
  Future<String?> saveText({required String name, required String text}) async {
    saved[name] = text.codeUnits;
    return name;
  }

  @override
  Future<String?> saveBytes({
    required String name,
    required List<int> bytes,
  }) async {
    saved[name] = bytes;
    return name;
  }

  @override
  Future<void> reveal(String path) async {}
}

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
  late _Folders folders;
  late ArtifactStore store;
  late _Script script;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('course_page');
    store = ArtifactStore(Directory('${dir.path}${Platform.pathSeparator}r'));
    script = _Script([]);
    folders = _Folders();
  });
  tearDown(() => removeTempDir(dir));

  Widget host(CourseView view, {bool provider = true}) {
    final e = AiTemplates.deepSeek.endpoint();
    final settings = AiProviderSettings(
      templateId: 'deepseek',
      address: AiTemplates.deepSeek.address,
      addedAt: DateTime(2026, 11, 30),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              const Scaffold(body: CoursePage(id: 'list:basics')),
        ),
      ],
    );
    return ProviderScope(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        courseViewProvider(_source).overrideWith((ref) async => view),
        aiArtifactStoreProvider.overrideWithValue(store),
        desktopFoldersProvider.overrideWithValue(folders),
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
      child: MTDesktopApp(
        child: MaterialApp.router(
          theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          routerConfig: router,
        ),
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
      'the page offers to summarise it', (tester) async {
    await tester.pumpWidget(host(_view()));
    await settle(tester);
    expect(find.text('Course summary'), findsOneWidget);
    expect(find.text('What is worth running yourself.'), findsOneWidget);
    expect(find.text('No summary'), findsOneWidget);
    expect(find.textContaining('1 lesson has no summary'), findsOneWidget);
    expect(find.text('Summarise them'), findsOneWidget);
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

  testWidgets('**the guard**: the course exports as Markdown, as a PDF and, '
      'once the cards are written, as an Anki file', (tester) async {
    script = _Script([_cards()]);
    await tester.pumpWidget(host(_view()));
    await settle(tester);
    await tester.tap(find.text('Review cards'));
    await settle(tester);
    await tester.tap(find.text('Write it'));
    await settle(tester);
    final context = tester.element(find.byType(CoursePage));
    final ref = tester
        .state<ConsumerState<CoursePage>>(find.byType(CoursePage))
        .ref;
    final view = _view();
    for (final form in CourseExport.values) {
      await tester.runAsync(
        () => exportCourse(context, ref, view, CourseTemplate.cards, form),
      );
      await tester.pump();
    }
    final names = folders.saved.keys.toList();
    expect(names.where((n) => n.endsWith('.md')), hasLength(1));
    expect(names.where((n) => n.endsWith('.txt')), hasLength(1));
    final pdf = folders.saved.entries.where((e) => e.key.endsWith('.pdf'));
    expect(String.fromCharCodes(pdf.single.value.take(4)), '%PDF');
    final anki = String.fromCharCodes(
      folders.saved.entries.firstWhere((e) => e.key.endsWith('.txt')).value,
    );
    expect(anki, startsWith('#separator:tab'));
    expect(anki, contains('What comes before the processor?'));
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

  testWidgets('a course with no summaries says why, and offers the batch', (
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
    expect(find.byType(CourseNone), findsOneWidget);
    expect(find.text('Summarise the lessons'), findsOneWidget);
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
        'ember_course_shown_${courseKey(listId: 'basics')}',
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
          cardProviderProvider.overrideWithValue(
            provider ? CardProvider(settings, 'deepseek-flash') : null,
          ),
        ],
        child: MTDesktopApp(
          child: MaterialApp(
            theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
            localizationsDelegates: MTLocalizations.localizationsDelegates,
            supportedLocales: MTLocalizations.supportedLocales,
            home: Scaffold(
              body: CourseButton(
                source: (listId: 'basics', folder: null),
                clips: clips,
                pill: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('**the guard**: a list of lessons with summaries shows the '
      'entry', (tester) async {
    await entry(tester, clips: lessons, cards: {_why, _hardware});
    expect(find.text('Course summary'), findsOneWidget);
  });

  testWidgets('**the guard**: a list of songs never shows it, even with a '
      'provider set up', (tester) async {
    await entry(tester, clips: songs);
    expect(find.text('Course summary'), findsNothing);
  });

  testWidgets('without a provider and with no summary, a list of lessons '
      'has nothing to make it from', (tester) async {
    await entry(tester, clips: lessons, provider: false);
    expect(find.text('Course summary'), findsNothing);
  });

  testWidgets('**the guard**: what the user chose wins over the guess, both '
      'ways', (tester) async {
    await entry(tester, clips: songs, choice: true);
    expect(find.text('Course summary'), findsOneWidget);
  });

  testWidgets('**the guard**: hidden by the user, a list of lessons shows '
      'no entry', (tester) async {
    await entry(
      tester,
      clips: lessons,
      cards: {_why, _hardware},
      choice: false,
    );
    expect(find.text('Course summary'), findsNothing);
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
    // One frame: what the user sees the instant the tab changes.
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
