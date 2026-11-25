import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/ai/ai_hold.dart';
import 'package:metube_super/features/ai/card_jobs.dart';
import 'package:metube_super/features/ai/hear_jobs.dart';
import 'package:metube_super/features/ai/translate_jobs.dart';
import 'package:metube_super/features/home/background_hold.dart';
import 'package:mt_ai/mt_ai.dart';

/// The job lists as a test sets them, without the privacy listeners.
class _Translations extends TranslateJobs {
  @override
  Map<String, TranslateJob> build() => const {};
  void put(Map<String, TranslateJob> jobs) => state = jobs;
}

class _Hearings extends HearJobs {
  @override
  Map<String, HearJob> build() => const {};
  void put(Map<String, HearJob> jobs) => state = jobs;
}

class _Cards extends CardJobs {
  @override
  Map<String, CardJob> build() => const {};
}

void main() {
  late List<String> calls;
  late ProviderContainer c;

  setUp(() {
    calls = [];
    c = ProviderContainer(
      overrides: [
        backgroundHoldProvider.overrideWithValue(
          BackgroundHold(
            start: (work) async {
              calls.add('start ${work.name}');
              return true;
            },
            stop: () async => calls.add('stop'),
          ),
        ),
        translateJobsProvider.overrideWith(_Translations.new),
        hearJobsProvider.overrideWith(_Hearings.new),
        cardJobsProvider.overrideWith(_Cards.new),
      ],
    );
    addTearDown(c.dispose);
    c.read(aiHoldProvider);
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('**the guard**: a translation under way holds the service, so it '
      'goes on after the user leaves; its end lets it go', () async {
    final t = c.read(translateJobsProvider.notifier) as _Translations;
    t.put({'u': const TranslateJob(to: 'ar', total: 40)});
    await settle();
    expect(calls, ['start ai']);
    t.put({'u': const TranslateJob(to: 'ar', done: 20, total: 40)});
    await settle();
    expect(calls, ['start ai'], reason: 'progress changes nothing');
    t.put({
      'u': TranslateJob(
        to: 'ar',
        failure: AiFailure(AiFailureKind.unreachable),
      ),
    });
    await settle();
    expect(calls, ['start ai', 'stop']);
  });

  test('a listening that found no speech holds nothing', () async {
    final h = c.read(hearJobsProvider.notifier) as _Hearings;
    h.put({'u': const HearJob(percent: 30)});
    await settle();
    expect(calls, ['start ai']);
    h.put({'u': const HearJob(silent: true)});
    await settle();
    expect(calls, ['start ai', 'stop']);
  });
}
