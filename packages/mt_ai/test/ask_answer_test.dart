import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ai/src/ask/ask_answer.dart';
import 'package:test/test.dart';

const _lab = 'https://www.youtube.com/watch?v=backup12';
const _cables = 'https://www.youtube.com/watch?v=cables01';

const _excerpts = [
  AskExcerpt(clip: _lab, title: 'Home Lab Hour', atSec: 30, text: 'You can'),
  AskExcerpt(clip: _lab, title: 'Home Lab Hour', atSec: 31, text: 'edit it'),
  AskExcerpt(clip: _cables, title: 'Cabling', atSec: 665, text: 'Not here.'),
  AskExcerpt(clip: _lab, title: 'Home Lab Hour', atSec: 860, text: 'Monthly'),
];

AskAnswer _check(List<Map<String, Object?>> sentences) => checkedAnswer(
  sentences,
  _excerpts,
  names: const {_lab: 'C1', _cables: 'C2'},
  steps: 1,
  usage: const AiUsage(),
  model: 'deepseek-flash',
  stop: AskStop.none,
);

void main() {
  test('**the guard**: a clip code the model wrote anyway reads as the '
      "clip's title; a code no clip has stays as written", () {
    final a = _check([
      {
        'text': 'في المقطع C2 يقول ذلك، ويوافقه C1، أما C9 فلا.',
        'evidence': [3],
      },
    ]);
    expect(
      a.sentences.single.text,
      'في المقطع «Cabling» يقول ذلك، ويوافقه «Home Lab Hour»، أما C9 فلا.',
    );
  });

  test('**the guard**: two citations of one clip seconds apart are one '
      'moment, listed once', () {
    final a = _check([
      {
        'text': 'You can edit it.',
        'evidence': [1, 2],
      },
      {
        'text': 'Not in the cabinet, and test monthly.',
        'evidence': [2, 3, 4],
      },
    ]);
    expect(
      [for (final c in a.citations) (c.clip, c.atSec)],
      [(_lab, 30), (_cables, 665), (_lab, 860)],
    );
    expect(a.sentences.map((s) => s.citations), [
      [1],
      [1, 2, 3],
    ]);
  });
}
