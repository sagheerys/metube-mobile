import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

ScreenText _screen(List<(int, String)> lines) => ScreenText(
  canonicalUrl: 'https://www.instagram.com/reel/abc',
  readAt: DateTime.utc(2026, 12, 1),
  lines: [for (final (s, t) in lines) ScreenLine(Duration(seconds: s), t)],
);

/// A reel that shows a skill, its link, the command that installs it and
/// a prompt, and asks for a comment to send them: all read off the screen.
void main() {
  final reel = _screen([
    (0, 'Comment SKILL and I will send it'),
    (2, 'The frontend design skill for Claude'),
    (4, 'github.com/anthropics/skills.'),
    (4, 'or https://claude.ai/skills/frontend-design)'),
    (6, 'npx skills add anthropics/frontend-design'),
    (7, '/frontend-design'),
    (9, 'You are a senior designer. Build a landing page'),
    (9, 'with a bold hero, two columns of features and'),
    (9, 'a single call to action at the end.'),
    (12, 'اكتب تعليقاً لأرسلها لك'),
    (14, 'mail me at someone@example.com'),
  ]);

  test('**the guard**: links are kept exactly as read, without the '
      'punctuation around them, and never from an e-mail address', () {
    final found = ScreenFindings.of(reel);
    expect(found.links.map((l) => l.text), [
      'github.com/anthropics/skills',
      'https://claude.ai/skills/frontend-design',
    ]);
    expect(found.links.first.at, const Duration(seconds: 4));
  });

  test('commands to type and mentions of a skill are found', () {
    final found = ScreenFindings.of(reel);
    expect(found.commands.map((c) => c.text), [
      'npx skills add anthropics/frontend-design',
      '/frontend-design',
    ]);
    expect(found.skills.map((s) => s.text), [
      'Comment SKILL and I will send it',
      'The frontend design skill for Claude',
      'npx skills add anthropics/frontend-design',
    ]);
  });

  test('**the guard**: lines read together are one prompt, whole and in '
      'order; short lines and Arabic captions are not', () {
    final found = ScreenFindings.of(reel);
    expect(found.prompts, hasLength(1));
    expect(found.prompts.single.at, const Duration(seconds: 9));
    expect(
      found.prompts.single.text,
      'You are a senior designer. Build a landing page with a bold hero, '
      'two columns of features and a single call to action at the end.',
    );
  });

  test('**the guard**: a frame of short captions is no prompt, however '
      'many there are (as read off a real reel)', () {
    final reel = _screen([
      for (final t in [
        'THE LETTER TEST',
        'Nebraska',
        'Boston',
        'one you lnow',
        'rs could only pass behoen people',
        'ach oth',
        'Rendered frame by frame, in code',
        'frame in',
      ])
        (22, t),
      for (final t in [
        'Images you like',
        'Videos you like',
        'YOUR BRAND',
        'Your colors',
        'and your logo',
        'Add your brand colors',
      ])
        (28, t),
    ]);
    expect(ScreenFindings.of(reel).prompts, isEmpty);
  });

  test('**the guard**: a repository as the card of a code host shows it is '
      'found, past the mark its icon left; a name in a caption is no '
      'command (as read off a real reel)', () {
    final found = ScreenFindings.of(
      _screen([
        (1, 'animated explainer'),
        (3, 'Claude Code'),
        (3, 'with Claude Code'),
        (6, '9 lemomo-ai / lemo-opuscar'),
        (6, 'install this skill'),
        (8, 'Works for TCP/IP and and/or'),
        (9, 'and/or'),
      ]),
    );
    expect(found.repos.map((r) => r.text), ['lemomo-ai/lemo-opuscar']);
    expect(found.repos.single.at, const Duration(seconds: 6));
    expect(found.commands, isEmpty);
    expect(found.skills.map((s) => s.text), ['install this skill']);
  });

  test('**the guard**: an address under a less common ending is a link, '
      'never a repository; a real repository still is one', () {
    final found = ScreenFindings.of(
      _screen([
        (14, 'github.com/qmk/qmk_firmware'),
        (18, 'qmk / qmk_firmware'),
        (20, 'docs.qmk.fm/newbs'),
        (22, 'notes.example.zz/page'),
      ]),
    );
    expect(found.links.map((l) => l.text), [
      'github.com/qmk/qmk_firmware',
      'docs.qmk.fm/newbs',
    ]);
    expect(found.repos.map((r) => r.text), ['qmk/qmk_firmware']);
  });

  test('a screen with nothing worth keeping finds nothing', () {
    expect(
      ScreenFindings.of(_screen([(0, 'Hello'), (3, 'مرحبا')])).isEmpty,
      isTrue,
    );
    expect(ScreenFindings.of(_screen([])).isEmpty, isTrue);
  });
}
