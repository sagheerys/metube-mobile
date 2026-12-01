import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../ai/privacy_data.dart';
import '../ai/results_sync.dart';
import '../library/library_providers.dart';
import '../playlists/playlists_providers.dart';
import '../transcripts/text_sources_state.dart';
import '../transcripts/transcripts_state.dart';
import 'phone_sync_settings.dart';
import 'sync_tree.dart';

export 'phone_sync_settings.dart';

final phoneSyncProvider = Provider((ref) {
  final sync = PhoneSync(ref);
  // A pending write must not fire once what it would read is gone.
  ref.onDispose(sync.dispose);
  return sync;
});

/// **One run of the sync**: read the other devices' files, merge them into
/// this phone, write its own file, and trade transcripts.
class PhoneSync {
  PhoneSync(this._ref);

  final Ref _ref;
  String? _written;
  Future<void>? _running;
  Timer? _soon;

  /// A failed run is tried again by itself, not left for the next change.
  final retry = SyncRetry();

  SyncLocal get _local => SyncLocal(
    store: _ref.read(keyValueStoreProvider),
    mutex: _ref.read(prefsMutexProvider),
  );

  SyncFolder? _folder(PhoneSyncSettings s) =>
      s.on ? SyncFolder(_ref.read(syncStorageProvider)(s.tree!)) : null;

  void dispose() {
    _soon?.cancel();
    retry.dispose();
  }

  /// Whether a run waits on [nudge]'s pause.
  @visibleForTesting
  bool get waiting => _soon?.isActive ?? false;

  /// A change here: written after a short pause, so a burst of tag taps is
  /// one write. Nothing at all while sync is off, not even a timer.
  void nudge() {
    if (_ref.read(phoneSyncSettingsProvider).valueOrNull?.on != true) return;
    _soon?.cancel();
    _soon = Timer(const Duration(seconds: 5), () => unawaited(run()));
  }

  /// Never two at once: one asked for during another waits, then runs, so
  /// it reads the folder as it is now.
  Future<void> run() async {
    for (var going = _running; going != null; going = _running) {
      await going;
    }
    final mine = _run();
    _running = mine;
    try {
      await mine;
    } finally {
      if (identical(_running, mine)) _running = null;
    }
  }

  Future<void> _run() async {
    final settings = await _ref.read(phoneSyncSettingsProvider.future);
    final folder = _folder(settings);
    if (folder == null) return;
    final store = _ref.read(keyValueStoreProvider);
    final now = DateTime.now();
    final myId = settings.deviceId!;
    try {
      final others = await folder.others(myId);
      final outcome = SyncMerge.forDevice(
        mine: await _local.read(deviceId: myId, deviceKind: 'phone'),
        others: [for (final d in others) d.snapshot],
        now: now.millisecondsSinceEpoch,
        lastSync: await store.getInt(PhoneSyncSettingsNotifier.lastKey),
      );
      if (await _local.apply(outcome.snapshot)) _refresh();
      final data = outcome.snapshot.encode();
      // Written when it changed, and at least daily though it did not,
      // or the others would take a quiet device's file for a gone one.
      final own = await folder.read(myId);
      if (data != _written ||
          own == null ||
          now.millisecondsSinceEpoch - own.writtenAt >
              SyncMerge.heartbeat.inMilliseconds) {
        await folder.write(
          outcome.snapshot.copyWith(writtenAt: now.millisecondsSinceEpoch),
        );
        _written = data;
      }
      await _transcripts(folder, myId, others, outcome.snapshot);
      await syncResults(_ref, folder, myId, others, outcome.snapshot);
      await store.setInt(
        PhoneSyncSettingsNotifier.lastKey,
        now.millisecondsSinceEpoch,
      );
      _report(
        PhoneSyncReport(at: now, devices: others, cameBack: outcome.cameBack),
      );
      retry.succeeded();
    } on Object catch (e) {
      // A folder moved or its permission taken back: said on the settings
      // line, never a crash.
      if (e is! PlatformException && e is! SyncStorageException) rethrow;
      unawaited(_ref.read(loggerProvider).log('sync failed: $e', tag: 'sync'));
      _report(PhoneSyncReport(at: now, failed: true));
      retry.failed(() => unawaited(run()));
    }
  }

  Future<void> _transcripts(
    SyncFolder folder,
    String myId,
    List<SyncDevice> others,
    SyncSnapshot merged,
  ) async {
    final local = await _ref.read(transcriptStoreProvider.future);
    final aiErasedAt = merged.aiErasedAt;
    final gone = TranscriptsGone.sinceIn(merged.transcriptsGone);
    final sync = SyncTranscripts(folder: folder, myId: myId, local: local);
    await _ref.read(aiEraserProvider).catchUp(sync, aiErasedAt);
    // What was deleted on any device goes here too, before collecting, so
    // it is not taken back from another's folder.
    final dropped = await sync.dropGone(gone);
    if (dropped.isNotEmpty) {
      final index = await _ref.read(transcriptIndexProvider.future);
      for (final url in {for (final t in dropped) t.canonicalUrl}) {
        index.remove(url);
        (await local.readFor(url)).forEach(index.add);
      }
      _ref.read(transcriptsRevisionProvider.notifier).state++;
    }
    final store = _ref.read(keyValueStoreProvider);
    if (await store.getBool(PhoneSyncSettingsNotifier.publishedKey) != true) {
      await sync.publishMissing(others);
      await store.setBool(PhoneSyncSettingsNotifier.publishedKey, true);
    }
    final added = await sync.collect(
      others,
      aiErasedAt: aiErasedAt,
      gone: gone,
    );
    if (added.isEmpty) return;
    final index = await _ref.read(transcriptIndexProvider.future);
    added.forEach(index.add);
    _ref.read(transcriptsRevisionProvider.notifier).state++;
  }

  /// A transcript this phone fetched, put where the others find it.
  Future<void> publish(Transcript transcript) async {
    final settings = _ref.read(phoneSyncSettingsProvider).valueOrNull;
    final folder = settings == null ? null : _folder(settings);
    if (folder == null) return;
    try {
      await SyncTranscripts(
        folder: folder,
        myId: settings!.deviceId!,
      ).publish(transcript);
    } on Object catch (e) {
      if (e is! PlatformException && e is! SyncStorageException) rethrow;
      // The next run publishes what is missing anyway.
    }
  }

  /// A transcript the user deleted here, taken back out of the sync
  /// folder; nothing when sync is off.
  Future<void> unpublish(Transcript transcript) async {
    final settings = _ref.read(phoneSyncSettingsProvider).valueOrNull;
    final folder = settings == null ? null : _folder(settings);
    if (folder == null) return;
    try {
      await SyncTranscripts(
        folder: folder,
        myId: settings!.deviceId!,
      ).unpublish(transcript);
    } on Object catch (e) {
      if (e is! PlatformException && e is! SyncStorageException) rethrow;
      // Out of reach: the copy stays there, and is not brought back here.
    }
  }

  /// **"Forget this device"**: its transcripts move to this phone's folder,
  /// then its folder goes.
  Future<void> forget(SyncDevice device) async {
    final settings = await _ref.read(phoneSyncSettingsProvider.future);
    final folder = _folder(settings);
    if (folder == null) return;
    await SyncTranscripts(
      folder: folder,
      myId: settings.deviceId!,
    ).adopt(device.id);
    await run();
  }

  void _report(PhoneSyncReport report) =>
      _ref.read(phoneSyncReportProvider.notifier).state = report;

  void _refresh() {
    _ref
      ..invalidate(libraryItemsProvider)
      ..invalidate(playlistsProvider)
      ..invalidate(tagCountsProvider);
    // A source chosen on the computer: the index follows it, and the
    // screens reading it are told once it has.
    _ref.read(textSourcesRevisionProvider.notifier).state++;
    unawaited(
      _ref.read(chosenSourcesProvider.future).then((_) {
        _ref.read(transcriptsRevisionProvider.notifier).state++;
      }),
    );
  }
}

/// **When the phone syncs**, for the life of the app: on opening, on coming
/// back to it (the computer may have changed something meanwhile), and on
/// leaving it, so the last position and tags are written before Android
/// may stop the app. A change made inside the app nudges a run too
/// ([PhoneSync.nudge]).
final phoneSyncRunnerProvider = Provider<void>((ref) {
  final settings = ref.watch(phoneSyncSettingsProvider).valueOrNull;
  if (settings == null || !settings.on) return;
  final sync = ref.read(phoneSyncProvider);
  unawaited(sync.run());
  final listener = AppLifecycleListener(
    onResume: () => unawaited(sync.run()),
    onPause: () => unawaited(sync.run()),
  );
  ref.onDispose(listener.dispose);
});
