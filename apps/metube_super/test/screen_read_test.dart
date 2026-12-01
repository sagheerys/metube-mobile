import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/screen/screen_data.dart';
import 'package:metube_super/features/screen/screen_port.dart';
import 'package:metube_super/features/screen/screen_send.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

const _reel = 'https://www.instagram.com/reel/skill0001';

/// One line of words as the phone's reader gives it, at height [y].
Map<String, Object> _line(String text, int y) => {
  'words': [
    for (final (i, w) in text.split(' ').indexed)
      {'t': w, 'x': i * 60, 'y': y, 'w': 50, 'h': 20},
  ],
};

/// The reader, answering as the phone's would, and noting what it was
/// asked for.
class _Reader implements ScreenReaderPort {
  _Reader(this.answer);

  final Object? answer;
  final asked = <({String? path, String? url, Duration step})>[];
  var cancelled = 0;

  @override
  Future<ScreenRead> read({
    String? path,
    String? url,
    Map<String, String> headers = const {},
    required Duration step,
    required int most,
    void Function(int done, int total)? onProgress,
  }) async {
    asked.add((path: path, url: url, step: step));
    onProgress?.call(1, 2);
    return screenReadFrom(answer);
  }

  /// What the phone gives as pictures: two frames.
  final picturesAsked = <String?>[];

  @override
  Future<ScreenRead> pictures({
    String? path,
    String? url,
    Map<String, String> headers = const {},
    required Duration step,
    required int most,
    void Function(int done, int total)? onProgress,
  }) async {
    picturesAsked.add(path);
    return screenPicturesFrom({
      'frames': [
        {
          'ms': 0,
          'jpeg': [0xFF, 0xD8, 1],
        },
        {
          'ms': 6000,
          'jpeg': [0xFF, 0xD8, 2],
        },
      ],
    });
  }

  @override
  Future<void> cancel() async => cancelled++;
}

/// Gemini, answering a screen reading with [lines], and noting what it
/// was sent.
final class _Gemini implements AiTransport {
  _Gemini(this.lines);

  final List<Map<String, String>> lines;
  final sent = <AiHttpRequest>[];

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent.add(request);
    return AiHttpResponse(
      status: 200,
      contentType: 'application/json',
      body: jsonEncode({
        'status': 'completed',
        'model': 'gemini-3.8-flash',
        'steps': [
          {
            'type': 'model_output',
            'content': [
              {
                'type': 'text',
                'text': jsonEncode({'lines': lines}),
              },
            ],
          },
        ],
        'usage': {'total_input_tokens': 900, 'total_output_tokens': 40},
      }),
    );
  }
}

/// Reading a reel's screen on the phone: frames read by the phone's own
/// reader, kept as the computer keeps them, and the links and commands
/// found in them.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('super_screen_'));
  tearDown(() async {
    for (var i = 0; i < 20; i++) {
      try {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
        return;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  ProviderContainer make(
    _Reader reader, {
    _Gemini? gemini,
    AiSendRules rules = AiSendRules.open,
  }) {
    final c = ProviderContainer(
      overrides: [
        if (gemini != null)
          screenSeeingMakerProvider.overrideWithValue(
            () async => ScreenSeeing(
              key: AiKey(
                'generativelanguage.googleapis.com',
                AiSecret('AIzaTest0000aaaa1111bbbb2222'),
              ),
              transport: gemini,
              rules: () async => rules,
            ),
          ),
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        apiClientProvider.overrideWithValue(null),
        screenStoreProvider.overrideWithValue(
          ScreenTextStore(Directory('${dir.path}/ai/screen')),
        ),
        screenReaderPortProvider.overrideWithValue(reader),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${dir.path}/log.txt'),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  LibraryItem item({String? path}) => LibraryItem(
    canonicalUrl: _reel,
    title: 'A skill for Claude',
    localPath: path,
    duration: const Duration(seconds: 30),
  );

  final frames = {
    'frames': [
      {
        'ms': 0,
        'lines': [_line('Comment SKILL to get it', 10)],
      },
      {
        'ms': 1500,
        'lines': [
          _line('github.com/anthropics/skills', 10),
          _line('npx skills add frontend-design', 40),
        ],
      },
      // The same caption again a frame later: kept once.
      {
        'ms': 3000,
        'lines': [_line('npx skills add frontend-design', 40)],
      },
    ],
    'lengthMs': 30000,
  };

  test('**the guard**: a reel read from its copy on the phone keeps its '
      'screen text as the computer does, and finds its link and its '
      'command', () async {
    final reader = _Reader(frames);
    final c = make(reader);
    await c.read(screenJobsProvider.notifier).read(item(path: '/clips/r.mp4'));
    expect(reader.asked.single.path, '/clips/r.mp4');
    expect(reader.asked.single.step, ScreenSampling.finest);
    final read = await c.read(screenTextForProvider(_reel).future);
    expect(read!.lines.map((l) => l.text), [
      'Comment SKILL to get it',
      'github.com/anthropics/skills',
      'npx skills add frontend-design',
    ]);
    final found = (await c.read(screenFindingsProvider(_reel).future))!;
    expect(found.links.single.text, 'github.com/anthropics/skills');
    expect(found.commands.single.text, 'npx skills add frontend-design');
    expect(c.read(screenJobsProvider), isEmpty);
  });

  test('**the guard**: a clip with no copy here and no server says so, and '
      'nothing is asked of the reader', () async {
    final reader = _Reader(frames);
    final c = make(reader);
    await c.read(screenJobsProvider.notifier).read(item());
    expect(c.read(screenJobsProvider)[_reel]!.failure, ScreenFailure.noSource);
    expect(reader.asked, isEmpty);
    expect(await c.read(screenTextForProvider(_reel).future), isNull);
  });

  test('the reader\'s failures are named, and a stop leaves nothing', () {
    expect(screenReadFrom({'error': 'frames'}).failure, ScreenFailure.frames);
    expect(screenReadFrom({'error': 'source'}).failure, ScreenFailure.noSource);
    expect(screenReadFrom({'error': 'missing'}).failure, ScreenFailure.missing);
    expect(screenReadFrom({'error': 'odd'}).failure, ScreenFailure.reader);
    expect(screenReadFrom('not a map').failure, ScreenFailure.reader);
    expect(screenReadFrom({'error': 'cancelled'}).cancelled, isTrue);
  });

  test('a stopped reading writes nothing and clears its line', () async {
    final c = make(_Reader({'error': 'cancelled'}));
    await c.read(screenJobsProvider.notifier).read(item(path: '/clips/r.mp4'));
    expect(c.read(screenJobsProvider), isEmpty);
    expect(await c.read(screenTextForProvider(_reel).future), isNull);
  });

  test('reading is off until the user turns it on', () async {
    final c = make(_Reader(frames));
    expect(await c.read(screenOnProvider.future), isFalse);
    await c.read(screenOnProvider.notifier).set(true);
    expect(c.read(screenOnProvider).value, isTrue);
  });

  group('sent to Gemini', () {
    final arabic = [
      {'at': '00:01', 'text': 'علّق «مهارة» وأرسلها لك'},
      {'at': '00:06', 'text': 'lemomo-ai / lemo-opuscar'},
    ];

    test(
      '**the guard**: nothing leaves until the user confirms with the '
      'pictures in view; then the lines are kept, as read by Gemini',
      () async {
        final gemini = _Gemini(arabic);
        final reader = _Reader(null);
        final c = make(reader, gemini: gemini);
        final shown = <int>[];
        await c.read(screenJobsProvider.notifier).see(
          item(path: '/clips/r.mp4'),
          (frames) async {
            shown.add(frames.length);
            expect(gemini.sent, isEmpty);
            return true;
          },
        );
        expect(shown, [2]);
        expect(gemini.sent, hasLength(1));
        final read = (await c.read(screenTextForProvider(_reel).future))!;
        expect(read.by, 'Gemini');
        expect(read.lines.map((l) => l.text), [
          'علّق «مهارة» وأرسلها لك',
          'lemomo-ai / lemo-opuscar',
        ]);
      },
    );

    test('**the guard**: put off at the last word, nothing is sent and '
        'nothing kept', () async {
      final gemini = _Gemini(arabic);
      final c = make(_Reader(null), gemini: gemini);
      await c
          .read(screenJobsProvider.notifier)
          .see(item(path: '/clips/r.mp4'), (_) async => false);
      expect(gemini.sent, isEmpty);
      expect(await c.read(screenTextForProvider(_reel).future), isNull);
      expect(c.read(screenJobsProvider), isEmpty);
    });

    test('**the guard**: a private clip is refused before a single frame is '
        'taken, and says why', () async {
      final gemini = _Gemini(arabic);
      final reader = _Reader(null);
      final c = make(
        reader,
        gemini: gemini,
        rules: const AiSendRules(private: PrivateList(folders: {'Family'})),
      );
      await c
          .read(screenJobsProvider.notifier)
          .see(
            LibraryItem(
              canonicalUrl: _reel,
              title: 'Home',
              localPath: '/clips/r.mp4',
              serverFilename: 'Family/r.mp4',
            ),
            (_) async => true,
          );
      expect(reader.picturesAsked, isEmpty);
      expect(gemini.sent, isEmpty);
      expect(
        c.read(screenJobsProvider)[_reel]!.sendFailure!.blockedBy,
        AiBlockedBy.privateClip,
      );
    });

    test('the phone\'s pictures arrive with their moments', () {
      final read = screenPicturesFrom({
        'frames': [
          {
            'ms': 1500,
            'jpeg': [1, 2],
          },
        ],
      });
      expect(read.pictures.single.at, const Duration(milliseconds: 1500));
      expect(
        screenPicturesFrom({'error': 'source'}).failure,
        ScreenFailure.noSource,
      );
      expect(screenPicturesFrom({'frames': []}).failure, ScreenFailure.frames);
    });
  });
}
