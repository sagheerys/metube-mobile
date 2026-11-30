import 'dart:io';

import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

const _url = 'https://www.youtube.com/watch?v=talk0000000';

Transcript _t(String source, String text) => Transcript(
  canonicalUrl: _url,
  language: 'ar',
  source: source,
  fetchedAt: DateTime.utc(2026, 12, 1),
  from: 'en',
  segments: [
    TranscriptSegment(
      start: Duration.zero,
      end: const Duration(seconds: 2),
      text: text,
    ),
  ],
);

/// A translation a linked assistant wrote: a model's work, kept in a file
/// of its own beside the provider's translation of the same language.
void main() {
  late Directory dir;
  late TranscriptStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mt_assistant_source_');
    store = TranscriptStore(dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('it is a model\'s translation, offered last', () {
    expect(Transcript.modelWrote(Transcript.assistant), isTrue);
    expect(Transcript.translated(Transcript.assistant), isTrue);
    expect(Transcript.translated(Transcript.speech), isFalse);
    expect(Transcript.sources.last, Transcript.assistant);
  });

  test(
    '**the guard**: it sits beside the provider\'s translation and the '
    'platform\'s text of the same language, taking neither\'s place',
    () async {
      await store.write(_t(Transcript.captions, 'platform'));
      await store.write(_t(Transcript.translation, 'provider'));
      await store.write(_t(Transcript.assistant, 'assistant'));
      final kept = await store.readFor(_url);
      expect(
        {for (final t in kept) t.source: t.segments.single.text},
        {
          Transcript.captions: 'platform',
          Transcript.translation: 'provider',
          Transcript.assistant: 'assistant',
        },
      );
    },
  );
}
