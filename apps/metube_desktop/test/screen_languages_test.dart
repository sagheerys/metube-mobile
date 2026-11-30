import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/screen/screen_data.dart';
import 'package:metube_desktop/data/screen/screen_engine.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'support/temp_dir.dart';

const _url = 'https://youtu.be/PwV9C0mD2Qo';

/// What the Arabic reader makes of an English screen: letters, no words.
/// On real English clips it is 2% to 5% of the lines; here one frame in
/// forty carries it.
const _noise = 'خـلالنلانظعقـحعنلا';

/// One line a reader returns, its words left to right at height [y].
Map<String, Object> _line(String text, int y) => {
  'words': [
    for (final (i, w) in text.split(' ').indexed)
      {'t': w, 'x': 10 + i * 80, 'y': y, 'w': 70, 'h': 20},
  ],
};

/// A frame's place in the clip, from its file named by millisecond.
int _at(File picture) =>
    int.parse(picture.uri.pathSegments.last.split('.').first) ~/ 1500;

/// Which readers a clip's screen is read with: the Arabic one only where
/// the clip has Arabic, so an English clip reads in about half the time
/// and keeps none of the Arabic reader's noise.
void main() {
  late Directory dir;
  late List<String> calls;
  late List<int> progress;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_screen_lang_');
    calls = [];
    progress = [];
  });
  tearDown(() => removeTempDir(dir));

  /// What the readers return for [p]; with [arabic], the screen carries an
  /// Arabic line in every frame.
  Map<String, Object> readOf(File p, List<String> languages, bool arabic) {
    final i = _at(p);
    return {
      'path': p.path,
      'read': {
        'en': [_line('Step $i of the build', 20)],
        if (languages.contains('ar') && (arabic || i % 40 == 4))
          'ar': [_line(arabic ? 'الخطوة $i في البناء' : _noise, 80)],
      },
    };
  }

  /// A clip of [count] frames; with [arabic], its screen carries Arabic.
  Future<ScreenText> read(int count, {required bool arabic}) async {
    final store = ScreenTextStore(Directory('${dir.path}/screen'));
    final item = LibraryItem(
      canonicalUrl: _url,
      title: 'Talk',
      onServer: false,
      localPath: (File('${dir.path}/talk.webm')..writeAsStringSync('x')).path,
    );
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        screenStoreProvider.overrideWithValue(store),
        screenWorkProvider.overrideWithValue(Directory('${dir.path}/work')),
        ocrLanguagesProvider.overrideWithValue(() async => {'ar', 'en'}),
        apiClientProvider.overrideWithValue(null),
        libraryItemsProvider.overrideWith((ref) async => [item]),
        frameTakerProvider.overrideWithValue(({
          required source,
          required headers,
          required into,
          required stop,
          spacing = FrameSpacing.screen,
          onProgress,
        }) async {
          await into.create(recursive: true);
          for (var i = 0; i < count; i++) {
            File('${into.path}/${'${i * 1500}'.padLeft(9, '0')}.jpg')
                .writeAsStringSync('x');
          }
          return FrameOutcome.done;
        }),
        screenOcrProvider.overrideWithValue(({
          required pictures,
          required languages,
          required work,
          onProgress,
        }) async {
          calls.add('${pictures.length} ${languages.join(',')}');
          for (var i = 1; i <= pictures.length; i++) {
            onProgress?.call(i);
          }
          return jsonEncode([
            for (final p in pictures) readOf(p, languages, arabic),
          ]);
        }),
      ],
    );
    addTearDown(c.dispose);
    c.listen(screenReaderProvider, (_, next) {
      if (next[_url] case final job?) progress.add(job.percent);
    });
    await c.read(screenReaderProvider.notifier).read(item);
    return (await store.read(_url))!;
  }

  bool anyArabic(ScreenText t) => t.lines.any((l) => isArabicLine(l.text));

  test(
    '**the guard**: a long clip with no Arabic reads its sample with both '
    'readers, the rest with the English one, and keeps no Arabic noise',
    () async {
      final text = await read(100, arabic: false);
      expect(calls, ['25 ar,en', '75 en']);
      expect(anyArabic(text), isFalse);
      expect(text.lines.where((l) => l.text.startsWith('Step')), isNotEmpty);
    },
  );

  test('a long clip with Arabic keeps both readers to the end', () async {
    final text = await read(100, arabic: true);
    expect(calls, ['25 ar,en', '75 ar,en']);
    expect(anyArabic(text), isTrue);
  });

  test('a short clip is read whole with both readers, and its noise still '
      'goes', () async {
    final text = await read(ScreenLanguages.wholeUpTo, arabic: false);
    expect(calls, ['${ScreenLanguages.wholeUpTo} ar,en']);
    expect(anyArabic(text), isFalse);
  });

  test('the share keeps rising to the end across the two readings', () async {
    await read(100, arabic: false);
    expect(progress, orderedEquals([...progress]..sort()));
    expect(progress.where((p) => p > 33), isNotEmpty);
  });
}
