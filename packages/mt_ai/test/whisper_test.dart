import 'dart:convert';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

/// whisper.cpp's `-oj` output, shaped as the real program writes it
/// (measured 2026-11-18 on a reel from the owner's library).
String output(List<(int, int, String)> lines, {String? detected = 'ar'}) =>
    jsonEncode({
      'params': {'model': 'm.bin', 'language': 'auto', 'translate': false},
      'result': {'language': ?detected},
      'transcription': [
        for (final (from, to, text) in lines)
          {
            'timestamps': {'from': '', 'to': ''},
            'offsets': {'from': from, 'to': to},
            'text': ' $text',
          },
      ],
    });

void main() {
  group('reading what was heard', () {
    test('lines keep their times and lose the leading space', () {
      final heard = HeardSpeech.parse(
        output([
          (100, 4540, 'في سكيل أسطورية 99% من مستخدمين الأي آي'),
          (4540, 8500, 'وهي بتحول الأي آي لأقوى مصمم إبداعي'),
        ]),
      )!;
      expect(heard.language, 'ar');
      expect(heard.segments, hasLength(2));
      expect(heard.segments.first.start, const Duration(milliseconds: 100));
      expect(heard.segments.first.text, startsWith('في'));
      expect(heard.isSilent, isFalse);
    });

    test('the detected language is kept in its base form', () {
      final heard = HeardSpeech.parse(
        output([(0, 1000, 'hello')], detected: 'en'),
      )!;
      expect(heard.language, 'en');
    });

    test('no speech is a result, not a failure', () {
      final heard = HeardSpeech.parse(output([]))!;
      expect(heard.isSilent, isTrue);
    });

    test('a clip that heard only a sign-off is silent', () {
      // The owner's reel of music and on-screen text, measured 2026-11-24.
      expect(
        HeardSpeech.parse(output([(70, 8490, 'Thank you.')], detected: 'en'))!
            .isSilent,
        isTrue,
      );
      expect(
        HeardSpeech.parse(
          output([(0, 2000, 'شكراً لكم'), (9000, 9800, 'Bye!')]),
        )!.isSilent,
        isTrue,
      );
    });

    test('a sign-off among real lines is kept', () {
      final heard = HeardSpeech.parse(
        output([
          (0, 3000, 'This is how the index works'),
          (3000, 4000, 'Thank you.'),
        ]),
      )!;
      expect(heard.isSilent, isFalse);
      expect(heard.segments.map((s) => s.text), [
        'This is how the index works',
        'Thank you.',
      ]);
    });

    test('anything that is not its output reads as nothing', () {
      expect(HeardSpeech.parse('not json'), isNull);
      expect(HeardSpeech.parse('[]'), isNull);
      expect(HeardSpeech.parse(output([], detected: null)), isNull);
    });
  });

  group('cleaning', () {
    TranscriptSegment line(int s, int e, String t) => TranscriptSegment(
      start: Duration(seconds: s),
      end: Duration(seconds: e),
      text: t,
    );

    test('a line looped through a quiet stretch is kept once', () {
      final clean = cleanSpeech([
        line(0, 2, 'وبعدين يبعد عنه'),
        line(2, 4, 'وبعدين يبعد عنه.'),
        line(4, 6, 'وبعدين يبعد عنه'),
        line(6, 8, 'ويرجع يساوي لك تصميم'),
      ]);
      expect(clean.map((s) => s.text), [
        'وبعدين يبعد عنه',
        'ويرجع يساوي لك تصميم',
      ]);
      expect(clean.first.end, const Duration(seconds: 6));
    });

    test('subtitlers\u2019 credits and sound tags go; real lines stay', () {
      final clean = cleanSpeech([
        line(0, 2, '[Music]'),
        line(2, 4, 'ترجمة نانسي قنقر'),
        line(4, 6, 'Thanks for watching!'),
        line(6, 8, 'the music in this clip is mine'),
        line(8, 9, '   '),
      ]);
      expect(clean.map((s) => s.text), [
        'Thanks for watching!',
        'the music in this clip is mine',
      ]);
    });
  });

  group('running the program', () {
    const job = WhisperJob(
      model: r'C:\m\ggml-large-v3-turbo-q5_0.bin',
      voiceModel: r'C:\m\ggml-silero-v5.1.2.bin',
      audio: r'C:\t\clip.wav',
      outputBase: r'C:\t\clip',
    );

    test('detects the language, uses the voice detector, writes JSON', () {
      final args = job.arguments;
      expect(args.sublist(args.indexOf('-l'), args.indexOf('-l') + 2), [
        '-l',
        'auto',
      ]);
      expect(args, containsAll(['--vad', '-oj', '-pp', '-np']));
      expect(args[args.indexOf('-vm') + 1], job.voiceModel);
      expect(args[args.indexOf('-mc') + 1], '0');
      expect(job.outputPath, r'C:\t\clip.json');
    });

    test('progress is read from its own lines only', () {
      expect(
        WhisperJob.progressIn(
          'whisper_print_progress_callback: progress =  34%',
        ),
        34,
      );
      expect(WhisperJob.progressIn('whisper_init_from_file: loading'), isNull);
    });
  });

  group('pace on this computer', () {
    test('nothing is promised before a clip has been done', () {
      expect(SpeechPace().estimate(const Duration(minutes: 10)), isNull);
    });

    test('the last five clips set it, and short ones do not count', () {
      var pace = SpeechPace();
      for (var i = 0; i < 6; i++) {
        pace = pace.add(
          audio: const Duration(minutes: 1),
          took: Duration(seconds: i == 0 ? 600 : 120),
        );
      }
      pace = pace.add(
        audio: const Duration(seconds: 3),
        took: const Duration(seconds: 30),
      );
      expect(pace.recent, hasLength(SpeechPace.window));
      expect(pace.ratio, 2.0);
      expect(
        pace.estimate(const Duration(minutes: 10)),
        const Duration(minutes: 20),
      );
    });
  });

  group('progress between the engine’s reports', () {
    const minute = Duration(minutes: 1);

    test('it moves with the time worked, and says what is left', () {
      final e = SpeechEstimate(const Duration(seconds: 100));
      final (:percent, :left) = e.at(const Duration(seconds: 30));
      expect(percent, 30);
      expect(left, const Duration(seconds: 70));
    });

    test(
      'the engine ahead of the clock wins, and the clock goes on from it',
      () {
        final e = SpeechEstimate(minute)
          ..reported(92, const Duration(seconds: 20));
        expect(e.at(const Duration(seconds: 20)).percent, 92);
        expect(e.at(const Duration(seconds: 23)).percent, 97);
      },
    );

    test('it never claims the end before the engine does', () {
      final e = SpeechEstimate(minute);
      expect(e.at(const Duration(minutes: 5)).percent, 97);
      e.reported(100, const Duration(minutes: 5));
      expect(e.at(const Duration(minutes: 5)).percent, 100);
    });

    test('no time worked, no movement: a frozen engine stands still', () {
      final e = SpeechEstimate(minute);
      final before = e.at(const Duration(seconds: 12)).percent;
      expect(e.at(const Duration(seconds: 12)).percent, before);
    });
  });
}
