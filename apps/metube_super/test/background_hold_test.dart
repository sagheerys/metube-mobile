import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/home/background_hold.dart';

void main() {
  late List<String> calls;
  late bool starts;
  late BackgroundHold hold;

  setUp(() {
    calls = [];
    starts = true;
    hold = BackgroundHold(
      start: (work) async {
        calls.add('start ${work.name}');
        return starts;
      },
      stop: () async => calls.add('stop'),
    );
  });

  test('**the guard**: a share ending does not stop the service a '
      'download still needs', () async {
    await hold.set('downloads', true);
    await hold.set('share', true);
    await hold.set('share', false);
    expect(calls, ['start downloads'], reason: 'the download would freeze');
    await hold.set('downloads', false);
    expect(calls, ['start downloads', 'stop']);
  });

  test('the same news twice changes nothing', () async {
    await hold.set('downloads', true);
    await hold.set('downloads', true);
    await hold.set('downloads', false);
    await hold.set('downloads', false);
    expect(calls, ['start downloads', 'stop']);
  });

  test('a start that failed is tried again on the next call', () async {
    starts = false;
    await hold.set('downloads', true);
    starts = true;
    await hold.set('downloads', true);
    expect(calls, ['start downloads', 'start downloads']);
  });

  test('**the guard**: AI work alone says so in the notification; a '
      'download beside it keeps its own words, and the service is never '
      'left off while either needs it', () async {
    await hold.set(BackgroundHold.ai, true);
    expect(calls, ['start ai']);
    await hold.set('downloads', true);
    expect(calls, ['start ai', 'stop', 'start downloads']);
    await hold.set(BackgroundHold.ai, true);
    expect(calls, hasLength(3), reason: 'nothing changed');
    await hold.set('downloads', false);
    expect(calls.sublist(3), ['stop', 'start ai']);
    await hold.set(BackgroundHold.ai, false);
    expect(calls.last, 'stop');
  });

  test(
    '**the guard**: the phone hearing a clip alone is named as such, '
    'not as AI work; beside other AI work, the words of that work stay',
    () async {
      await hold.set(BackgroundHold.speech, true);
      expect(calls, ['start speech']);
      await hold.set(BackgroundHold.ai, true);
      expect(calls, ['start speech', 'stop', 'start ai']);
      await hold.set(BackgroundHold.ai, false);
      expect(calls.sublist(3), ['stop', 'start speech']);
      await hold.set(BackgroundHold.speech, false);
      expect(calls.last, 'stop');
    },
  );
}
