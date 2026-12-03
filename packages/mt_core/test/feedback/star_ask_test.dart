import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

/// The star question: after the third finished download, at most twice,
/// and never after a star or "Don't show this again".
void main() {
  late MemoryKeyValueStore store;
  late StarAsk ask;
  late DateTime today;

  setUp(() {
    today = DateTime(2027, 1, 1);
    store = MemoryKeyValueStore();
    ask = StarAsk(store: store, mutex: PrefsMutex(), now: () => today);
  });

  Future<void> finish(int n) async {
    for (var i = 0; i < n; i++) {
      await ask.countFinished();
    }
  }

  test('**the guard**: never on a first launch, and not before the third '
      'finished download', () async {
    expect(await ask.isDue(), isFalse);
    await finish(2);
    expect(await ask.isDue(), isFalse);
    await finish(1);
    expect(await ask.isDue(), isTrue);
  });

  test('**the guard**: "Maybe later" asks once more, twenty downloads and '
      'thirty days on, then never', () async {
    await finish(3);
    await ask.shown();
    expect(await ask.isDue(), isFalse);
    today = today.add(const Duration(days: 30));
    await finish(19);
    expect(await ask.isDue(), isFalse);
    await finish(1);
    expect(await ask.isDue(), isTrue);
    await ask.shown();
    today = today.add(const Duration(days: 400));
    await finish(100);
    expect(await ask.isDue(), isFalse);
  });

  test('**the guard**: twenty downloads in a day do not bring it back '
      'before thirty days', () async {
    await finish(3);
    await ask.shown();
    await finish(40);
    today = today.add(const Duration(days: 29));
    expect(await ask.isDue(), isFalse);
    today = today.add(const Duration(days: 1));
    expect(await ask.isDue(), isTrue);
  });

  test('**the guard**: thirty days alone do not bring it back without '
      'twenty more downloads', () async {
    await finish(3);
    await ask.shown();
    today = today.add(const Duration(days: 90));
    await finish(19);
    expect(await ask.isDue(), isFalse);
  });

  test('**the guard**: a star or "Don\'t show this again" ends it, however '
      'many downloads follow', () async {
    await finish(3);
    await ask.end();
    expect(await ask.isDue(), isFalse);
    today = today.add(const Duration(days: 400));
    await finish(100);
    expect(await ask.isDue(), isFalse);
  });

  test(
    '**the guard**: two downloads ending together are both counted',
    () async {
      await Future.wait([ask.countFinished(), ask.countFinished()]);
      expect(await store.getInt(StarAsk.countKey), 2);
    },
  );

  test('what was answered is kept: a new run reads the same store', () async {
    await finish(3);
    await ask.shown();
    final next = StarAsk(store: store, mutex: PrefsMutex(), now: () => today);
    expect(await next.isDue(), isFalse);
    await next.end();
    expect(await ask.isDue(), isFalse);
  });

  test('**the guard**: the pages are the public repository\'s, from the one '
      'constant the updates read', () {
    expect(StarAsk.repoUrl, 'https://github.com/${MTConstants.updateRepo}');
    expect(StarAsk.repoUrl, 'https://github.com/sagheerys/metube-mobile');
    expect(StarAsk.ideasUrl, '${StarAsk.repoUrl}/issues/new/choose');
  });
}
