import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/ai/ai_ends.dart';
import 'package:metube_super/features/ai/ai_progress_notice.dart';
import 'package:metube_super/features/ai/processing_rows.dart';

const _url = 'https://www.youtube.com/watch?v=keys0000000';

ProcessingRow _row(
  AiWork work, {
  double? progress,
  int step = 1,
  int steps = 1,
  bool waiting = false,
}) => ProcessingRow(
  work: work,
  canonicalUrl: _url,
  title: 'Mechanical Keyboards',
  phase: ProcessingPhase.running,
  progress: progress,
  step: step,
  steps: steps,
  waiting: waiting,
);

void main() {
  late List<(String, String, int?)> shown;
  late int cleared;
  late bool switchOn;
  late AiProgressNotice notice;

  setUp(() {
    shown = [];
    cleared = 0;
    switchOn = true;
    notice = AiProgressNotice(
      show: (title, body, percent) async => shown.add((title, body, percent)),
      clear: () async => cleared++,
      on: () async => switchOn,
    );
  });

  Future<void> update(List<ProcessingRow> rows, {bool away = true}) =>
      notice.update(rows, away: away, words: (r) => 'words of ${r.work.name}');

  test('**the guard**: away from the app, the work under way is posted '
      'with its words and how far it is', () async {
    await update([_row(AiWork.translate, progress: 16 / 40)]);
    expect(shown.single.$2, 'words of translate');
    expect(shown.single.$1, contains('Mechanical Keyboards'));
    expect(shown.single.$3, 40);
  });

  test('**the guard**: in the app, or with the switch off, nothing is '
      'posted', () async {
    await update([_row(AiWork.translate, progress: .4)], away: false);
    switchOn = false;
    await update([_row(AiWork.translate, progress: .5)]);
    expect(shown, isEmpty);
  });

  test('the same words are posted once; a new percent posts again', () async {
    await update([_row(AiWork.hear, progress: .3)]);
    await update([_row(AiWork.hear, progress: .3)]);
    await update([_row(AiWork.hear, progress: .31)]);
    expect(shown.map((s) => s.$3), [30, 31]);
  });

  test('**the guard**: when nothing runs, the line it posted goes; one '
      'never posted is left to the service', () async {
    await update(const []);
    expect(cleared, 0);
    await update([_row(AiWork.summary)]);
    await update(const []);
    expect(cleared, 1);
  });

  test('back in the app and away again, the line is posted again over the '
      "service's words", () async {
    await update([_row(AiWork.translate, progress: .4)]);
    await update([_row(AiWork.translate, progress: .4)], away: false);
    await update([_row(AiWork.translate, progress: .4)]);
    expect(shown, hasLength(2));
  });

  test('a waiting clip stands at 0, a summary in parts at its part, and '
      'work that cannot say has a moving bar', () async {
    await update([_row(AiWork.hear, progress: 0, waiting: true)]);
    await update([_row(AiWork.summary, step: 2, steps: 4)]);
    await update([_row(AiWork.tags)]);
    expect(shown.map((s) => s.$3), [0, 25, null]);
  });
}
