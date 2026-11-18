import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:metube_desktop/data/speech/speech_engine.dart';
import 'package:metube_desktop/platform/audio_extract.dart';
import 'package:metube_desktop/platform/whisper_process.dart';
import 'package:mt_ai/mt_ai.dart';

/// A clip's sound through the **real** libmpv, and the real speech engine
/// as its own process, which a widget test cannot reach. Run on Windows:
///
///     flutter test integration_test/speech_test.dart -d windows
///
/// The engine part needs the engine and a model, which are not in the
/// repository: it runs when `EMBER_SPEECH_LAB` names a folder holding
/// `whisper-cli.exe` with its libraries, `ggml-small-q5_1.bin` and
/// `ggml-silero-v5.1.2.bin`, and `EMBER_SPEECH_CLIP` a clip with speech.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final fixtures = '${Directory.current.path}/integration_test/fixtures';
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('ember_speech_it_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<(AudioOutcome, File)> extract(
    String source, {
    Map<String, String> headers = const {},
  }) async {
    final wav = File('${tmp.path}/out.wav');
    final outcome = await extractSpeechAudio(
      source: source,
      headers: headers,
      into: wav,
      stop: File('${tmp.path}/out.stop'),
    );
    return (outcome, wav);
  }

  testWidgets('a sound file becomes 16 kHz mono WAV of its length', (_) async {
    final (outcome, wav) = await extract('$fixtures/cover.opus');
    expect(outcome, AudioOutcome.done);
    final length = wavLength(wav)!;
    expect(length.inMilliseconds, inInclusiveRange(900, 1100));
    final header = wav.readAsBytesSync().sublist(0, 44);
    // RIFF, one channel, 16000 a second.
    expect(String.fromCharCodes(header.sublist(0, 4)), 'RIFF');
    expect(header[22], 1);
    expect(header[24] | header[25] << 8, 16000);
  });

  testWidgets('a video with no sound track is said to have none', (_) async {
    final (outcome, _) = await extract('$fixtures/portrait.mp4');
    expect(outcome, AudioOutcome.noSound);
  });

  testWidgets('a file that is not there is a failure', (_) async {
    final (outcome, _) = await extract('${tmp.path}/missing.mp4');
    expect(outcome, AudioOutcome.failed);
  });

  testWidgets('the server file is read with the server’s own password', (
    _,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final asked = <String?>[];
    server.listen((r) async {
      asked.add(r.headers.value(HttpHeaders.authorizationHeader));
      if (r.headers.value(HttpHeaders.authorizationHeader) != 'Basic dTpw') {
        r.response.statusCode = 401;
      } else {
        r.response.add(File('$fixtures/cover.mp3').readAsBytesSync());
      }
      await r.response.close();
    });
    addTearDown(() => server.close(force: true));
    final url = 'http://127.0.0.1:${server.port}/cover.mp3';
    final (refused, _) = await extract(url);
    expect(refused, AudioOutcome.failed);
    final (outcome, wav) = await extract(
      url,
      headers: const {'Authorization': 'Basic dTpw'},
    );
    expect(outcome, AudioOutcome.done);
    expect(wavLength(wav)!.inMilliseconds, greaterThan(800));
    expect(asked, contains('Basic dTpw'));
  });

  final lab = Platform.environment['EMBER_SPEECH_LAB'];
  final clip = Platform.environment['EMBER_SPEECH_CLIP'];
  testWidgets(
    'the engine writes down a real clip, frozen and let go on the way',
    (_) async {
      final (outcome, wav) = await extract(clip!);
      expect(outcome, AudioOutcome.done);
      final job = WhisperJob(
        model: '$lab/ggml-small-q5_1.bin',
        voiceModel: '$lab/ggml-silero-v5.1.2.bin',
        audio: wav.path,
        outputBase: '${tmp.path}/heard',
      );
      final run = await WhisperProcess.start('$lab/whisper-cli.exe', job);
      final seen = <int>[];
      run.progress.listen(seen.add);
      run.freeze();
      await Future<void>.delayed(const Duration(seconds: 2));
      final whileFrozen = seen.length;
      await Future<void>.delayed(const Duration(seconds: 2));
      expect(seen.length, whileFrozen, reason: 'no progress while frozen');
      run.resume();
      expect(await run.exitCode, 0);
      final heard = HeardSpeech.parse(File(job.outputPath).readAsStringSync())!;
      expect(heard.isSilent, isFalse);
      expect(seen.last, 100);
    },
    skip: lab == null || clip == null,
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
