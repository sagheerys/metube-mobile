import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

void main() {
  bool wanted({
    bool on = true,
    bool looking = false,
    bool automatic = false,
    bool failed = false,
    int seconds = 60,
  }) => aiNoticeWanted(
    on: on,
    looking: looking,
    automatic: automatic,
    failed: failed,
    took: Duration(seconds: seconds),
  );

  test('**the guard**: long work the user asked for tells its end; a '
      'short one does not, a failure always does', () {
    expect(wanted(seconds: 25), isTrue);
    expect(wanted(seconds: 8), isFalse);
    expect(wanted(seconds: 3, failed: true), isTrue);
  });

  test('**the guard**: automatic work never announces success, only a '
      'failure', () {
    expect(wanted(automatic: true, seconds: 600), isFalse);
    expect(wanted(automatic: true, failed: true), isTrue);
  });

  test('nothing while the user is looking, or with notifications off', () {
    expect(wanted(looking: true), isFalse);
    expect(wanted(looking: true, failed: true), isFalse);
    expect(wanted(on: false, failed: true), isFalse);
  });

  test('the switch is on until the user turns it off, per app', () async {
    final prefs = MemoryKeyValueStore();
    AiProviderStore storeFor(String prefix) => AiProviderStore(
      store: prefs,
      secrets: MemorySecretStore(),
      mutex: PrefsMutex(),
      prefix: prefix,
    );
    final ember = storeFor('ember_');
    expect(await ember.noticesOn(), isTrue);
    await ember.setNoticesOn(false);
    expect(await ember.noticesOn(), isFalse);
    expect(await storeFor('').noticesOn(), isTrue);
    await ember.setNoticesOn(true);
    expect(await ember.noticesOn(), isTrue);
  });
}
