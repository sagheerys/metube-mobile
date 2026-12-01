import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/screen/screen_data.dart';
import 'package:metube_super/features/screen/screen_port.dart';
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

  @override
  Future<void> cancel() async => cancelled++;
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

  ProviderContainer make(_Reader reader) {
    final c = ProviderContainer(
      overrides: [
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
}
