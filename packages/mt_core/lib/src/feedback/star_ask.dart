import '../constants/mt_constants.dart';
import '../storage/key_value_store.dart';

/// **When to ask for a star on GitHub**, once a user has seen the app work:
/// after the third download that finished, and at most twice.
///
/// "Maybe later" brings the question back once, after [_again] more
/// finished downloads and [_wait] at least, so that someone who downloads
/// a lot is not asked again within a month; a star, "Don't show this
/// again" or the second showing ends it. Nothing is sent anywhere: the
/// count is kept beside the settings and read only here.
///
/// A store of its own rather than fields in an app's settings, so the
/// question touches neither their loading nor their saving.
class StarAsk {
  StarAsk({required this.store, required this.mutex, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final KeyValueStore store;
  final PrefsMutex mutex;
  final DateTime Function() _now;

  static const String countKey = 'star_ask_finished';
  static const String _shownKey = 'star_ask_shown';
  static const String _atKey = 'star_ask_shown_at';
  static const String _onKey = 'star_ask_shown_on';
  static const String _doneKey = 'star_ask_done';

  /// What is about this install, not the person: how many downloads ended
  /// here and when the question was put. Kept out of every backup, so a
  /// restore on a fresh install brings no question due at its first
  /// launch. The answer is the person's and travels with their backup:
  /// who said "Don't show this again" is not asked after a reinstall.
  static const Set<String> installKeys = {countKey, _shownKey, _atKey, _onKey};

  /// Finished downloads before the first question.
  static const int first = 3;

  /// The most the question is ever put.
  static const int _most = 2;

  /// Finished downloads after "Maybe later" before the second.
  static const int _again = 20;

  /// Time after "Maybe later" before the second, whatever the count.
  static const Duration _wait = Duration(days: 30);

  /// The repository's page, where the star is.
  static const String repoUrl = 'https://github.com/${MTConstants.updateRepo}';

  /// Where an idea or a problem is written: GitHub's issue-template chooser.
  static const String ideasUrl = '$repoUrl/issues/new/choose';

  /// Counts one more download that finished. Under the lock: two downloads
  /// ending together would both read the same count and one would be lost.
  Future<void> countFinished() => mutex.run(() async {
    final count = await store.getInt(countKey) ?? 0;
    await store.setInt(countKey, count + 1);
  });

  /// Whether the question is due now.
  Future<bool> isDue() async {
    if (await store.getBool(_doneKey) ?? false) return false;
    final count = await store.getInt(countKey) ?? 0;
    final shown = await store.getInt(_shownKey) ?? 0;
    if (shown >= _most) return false;
    if (shown == 0) return count >= first;
    final askedAt = await store.getInt(_atKey) ?? 0;
    final askedOn = DateTime.fromMillisecondsSinceEpoch(
      await store.getInt(_onKey) ?? 0,
    );
    return count >= askedAt + _again && !_now().isBefore(askedOn.add(_wait));
  }

  /// Notes that the question was put, so that it is not put again on the
  /// next look at the library: the count and the day it was put are where
  /// "Maybe later" starts counting from.
  Future<void> shown() => mutex.run(() async {
    final shown = await store.getInt(_shownKey) ?? 0;
    await store.setInt(_shownKey, shown + 1);
    await store.setInt(_atKey, await store.getInt(countKey) ?? 0);
    await store.setInt(_onKey, _now().millisecondsSinceEpoch);
  });

  /// A star given, or "Don't show this again": never asked again.
  Future<void> end() => mutex.run(() => store.setBool(_doneKey, true));
}
