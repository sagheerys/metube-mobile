import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:metube_desktop/data/screen/screen_engine.dart';
import 'package:metube_desktop/platform/frame_take.dart';
import 'package:metube_desktop/platform/windows_ocr.dart';
import 'package:mt_ai/mt_ai.dart';

/// Frames through the **real** libmpv and Windows' own text reader, which
/// a widget test cannot reach. Run on Windows:
///
///     flutter test integration_test/screen_test.dart -d windows
///
/// The last test reads a real clip with text on screen when
/// `EMBER_SCREEN_CLIP` names one.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final fixtures = '${Directory.current.path}/integration_test/fixtures';
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('ember_screen_it_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<(FrameOutcome, List<File>)> take(String source) async {
    final into = Directory('${tmp.path}/frames');
    final outcome = await takeFrames(
      source: source,
      headers: const {},
      into: into,
      stop: File('${tmp.path}/stop'),
    );
    final files = into.existsSync()
        ? into.listSync().whereType<File>().toList()
        : <File>[];
    return (outcome, files);
  }

  testWidgets('a video gives frames named by their millisecond', (_) async {
    final (outcome, files) = await take('$fixtures/portrait.mp4');
    expect(outcome, FrameOutcome.done);
    expect(files, isNotEmpty);
    final names = [for (final f in files) f.uri.pathSegments.last]..sort();
    expect(names.first, '000000000.jpg');
    expect(names.length, 2, reason: 'a 2.5 s clip, one frame each 1.5 s');
  });

  testWidgets('a sound file with a cover has no screen to read', (_) async {
    final (outcome, files) = await take('$fixtures/cover.mp3');
    expect(outcome, FrameOutcome.noPicture);
    expect(files, isEmpty);
  });

  testWidgets('a file that is not there is a failure', (_) async {
    final (outcome, _) = await take('${tmp.path}/missing.mp4');
    expect(outcome, FrameOutcome.failed);
  });

  testWidgets('Windows says which readers it has', (_) async {
    final languages = await installedOcrLanguages();
    expect(languages, contains('en'));
  });

  final clip = Platform.environment['EMBER_SCREEN_CLIP'];
  testWidgets(
    'a real clip: frames, both readers, and the lines in reading order',
    (_) async {
      final (outcome, files) = await take(clip!);
      expect(outcome, FrameOutcome.done);
      final seen = <int>[];
      final raw = await readScreenText(
        pictures: files..sort((a, b) => a.path.compareTo(b.path)),
        languages: const ['ar', 'en'],
        work: Directory('${tmp.path}/work'),
        onProgress: seen.add,
      );
      expect(raw, isNotNull);
      final frames = ScreenFrame.parse(raw!, (path) {
        final name = path.split(RegExp(r'[\\/]')).last.split('.').first;
        return Duration(milliseconds: int.parse(name));
      })!;
      expect(frames.length, files.length);
      expect(seen.last, files.length);
      final lines = collectScreenLines(frames);
      expect(lines, isNotEmpty);
      expect(
        lines.map((l) => l.at),
        orderedEquals([...lines.map((l) => l.at)]..sort()),
      );
    },
    skip: clip == null,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
