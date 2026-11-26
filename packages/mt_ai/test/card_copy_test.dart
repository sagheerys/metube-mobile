import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

String _clock(Duration at) =>
    '${at.inMinutes}:${(at.inSeconds % 60).toString().padLeft(2, '0')}';

String _copy(ClipCard card, {List<String>? footer, String title = 'Clip'}) =>
    summaryCopyText(
      title: title,
      canonicalUrl: 'https://www.youtube.com/watch?v=abc',
      card: card,
      pointsHeading: 'Key points',
      mentionsHeading: 'Mentioned in the clip',
      kindName: (kind) => kind.name,
      clock: _clock,
      footer: footer ?? const ['AI-generated · \u2068model-x\u2069 · Nov 26'],
    );

const _basis = CardBasis(source: 'youtube', language: 'en');

void main() {
  test('**the guard**: the copy carries everything the card shows, in its '
      'order, and ends with the line that says a model wrote it', () {
    const card = ClipCard(
      summary: 'A short tour of the editor.',
      basis: _basis,
      points: [
        (at: Duration(seconds: 42), text: 'Opens the project'),
        (at: Duration(minutes: 2, seconds: 5), text: 'Exports the video'),
      ],
      mentions: [
        CardMention(
          name: 'Remotion',
          kind: MentionKind.tool,
          evidence: MentionEvidence.spoken,
          at: Duration(minutes: 1),
          url: 'https://remotion.dev',
        ),
        CardMention(
          name: 'FFmpeg',
          kind: MentionKind.program,
          evidence: MentionEvidence.screen,
        ),
      ],
    );
    expect(
      _copy(card),
      'Clip\n'
      'https://www.youtube.com/watch?v=abc\n'
      '\n'
      'A short tour of the editor.\n'
      '\n'
      'Key points\n'
      '0:42  Opens the project\n'
      '2:05  Exports the video\n'
      '\n'
      'Mentioned in the clip\n'
      '- Remotion (tool) · 1:00\n'
      '  https://remotion.dev\n'
      '- FFmpeg (program)\n'
      '\n'
      'AI-generated · model-x · Nov 26',
    );
  });

  test('a card with no points or mentions has no empty headings', () {
    const card = ClipCard(summary: 'Only the paragraph.', basis: _basis);
    final text = _copy(card, footer: const ['AI-generated', '', 'Edited']);
    expect(text, isNot(contains('Key points')));
    expect(text, isNot(contains('Mentioned')));
    expect(text, endsWith('Only the paragraph.\n\nAI-generated\nEdited'));
  });

  test('the marks that steer direction on screen do not reach the '
      'clipboard', () {
    const card = ClipCard(summary: '\u2066ملخص\u2069 \u200Fهنا', basis: _basis);
    final text = _copy(card, title: '\u2068عنوان\u2069');
    expect(text, startsWith('عنوان\n'));
    expect(
      RegExp('[\u200E\u200F\u202A-\u202E\u2066-\u2069]').hasMatch(text),
      isFalse,
    );
  });
}
