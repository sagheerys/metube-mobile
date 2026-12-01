import 'dart:io';

import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('mt_screen_'));
  tearDown(() => dir.deleteSync(recursive: true));

  const url = 'https://youtu.be/PwV9C0mD2Qo';
  final text = ScreenText(
    canonicalUrl: url,
    readAt: DateTime.utc(2026, 11, 19, 4),
    lines: const [
      ScreenLine(
        Duration(seconds: 172),
        'ollama launch openclaw --model qwen3.5',
      ),
      ScreenLine(Duration(seconds: 180), 'لما تطلب منه'),
    ],
  );

  test('screen text survives its file', () async {
    final store = ScreenTextStore(dir);
    await store.write(text);
    final back = (await store.read(url))!;
    expect(back.lines.map((l) => l.text), [
      'ollama launch openclaw --model qwen3.5',
      'لما تطلب منه',
    ]);
    expect(back.lines.first.at, const Duration(seconds: 172));
    expect(back.readAt, DateTime.utc(2026, 11, 19, 4));
  });

  test(
    'a clip never read reads as none, and an empty reading is kept',
    () async {
      final store = ScreenTextStore(dir);
      expect(await store.read(url), isNull);
      await store.write(
        ScreenText(
          canonicalUrl: url,
          readAt: DateTime.utc(2026),
          lines: const [],
        ),
      );
      expect((await store.read(url))!.isEmpty, isTrue);
    },
  );

  test('a file from a newer app, or broken, reads as none', () async {
    final store = ScreenTextStore(dir);
    await store.write(text);
    final file = dir.listSync().whereType<File>().single;
    file.writeAsStringSync(
      file.readAsStringSync().replaceFirst('"schema":1', '"schema":9'),
    );
    expect(await store.read(url), isNull);
    file.writeAsStringSync('{not json');
    expect(await store.read(url), isNull);
  });

  test('it never lands in the transcripts folder or reads as a transcript', () {
    expect(Transcript.fromJson(text.toJson()), isNull);
  });

  test('**the guard**: who read the screen is kept when a provider did, '
      'and a file without it reads as read here', () {
    final seen = ScreenText(
      canonicalUrl: 'https://www.instagram.com/reel/a',
      readAt: DateTime.utc(2026, 12, 1),
      lines: const [ScreenLine(Duration(seconds: 1), 'x')],
      by: 'Gemini',
    );
    expect(ScreenText.fromJson(seen.toJson())!.by, 'Gemini');
    final here = ScreenText(
      canonicalUrl: 'https://www.instagram.com/reel/a',
      readAt: DateTime.utc(2026, 12, 1),
      lines: const [],
    );
    expect(here.toJson().containsKey('by'), isFalse);
    expect(ScreenText.fromJson(here.toJson())!.by, isNull);
  });
}
