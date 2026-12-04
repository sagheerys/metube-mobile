import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import '../ai/privacy_data.dart';
import 'link_item.dart';
import 'link_selection.dart';
import 'link_settings.dart';
import 'prepare_sweep.dart';

/// Clips a linked assistant pointed at, to mark in the library.
class PointedClips {
  const PointedClips({
    required this.urls,
    required this.serial,
    this.assistant,
  });

  /// Their canonical URLs, in the order the assistant gave them.
  final List<String> urls;

  /// The assistant's name as the user knows it, when it gave one.
  final String? assistant;

  /// New for each request, so pointing again at the same clips still
  /// brings the window forward and scrolls to them.
  final int serial;

  bool contains(String url) => urls.contains(url);
}

final pointWorkerProvider = NotifierProvider<PointWorker, PointedClips?>(
  PointWorker.new,
);

/// Reads the requests to point at clips that the companion writes, while
/// the app is open, and keeps the sign of life the companion's two
/// pointing tools look for.
///
/// The requests come from a folder any program on the computer can write
/// to, so each is checked here: the switch on, the request fresh, and every
/// clip in the link scope and not private. A request can only mark clips;
/// nothing here deletes, moves or changes one.
class PointWorker extends Notifier<PointedClips?> {
  static const _tick = Duration(seconds: 1);
  static const _renewAlive = Duration(seconds: 15);

  Timer? _timer;
  DateTime? _aliveAt;
  bool _polling = false, _gone = false;
  int _serial = 0;

  DateTime _now() => DateTime.now().toUtc();

  @override
  PointedClips? build() {
    final files = ref.watch(pointFilesProvider);
    _gone = false;
    ref.onDispose(() {
      _gone = true;
      _timer?.cancel();
    });
    if (files == null) return null;
    // Turned off, the marks go with the permission that made them.
    ref.listen(linkAllowsPointProvider, (_, allowed) {
      if (!allowed) state = null;
    });
    _timer = Timer.periodic(_tick, (_) => unawaited(_poll(files)));
    return null;
  }

  /// "Clear" on the bar: the marks go; the clips stay as they were.
  void clear() => state = null;

  bool get _linkOn =>
      ref.read(linkSettingsProvider).on && !ref.read(aiOffProvider);

  Future<void> _poll(PointFiles files) async {
    if (_polling) return;
    _polling = true;
    try {
      final now = _now();
      await _keepAlive(files, now);
      // Each wait may outlast the window (or a test's container): nothing
      // is read from it once it is gone.
      if (_gone || !linkScopeReady(ref)) return;
      if (!await files.inbox.exists() || _gone) return;
      final allowed = ref.read(linkAllowsPointProvider);
      await for (final entry in files.inbox.list()) {
        if (_gone) return;
        if (entry is! File) continue;
        final name = entry.uri.pathSegments.last;
        final request = name == PointFiles.requestName
            ? await PointFiles.readRequest(entry)
            : null;
        await deleteQuietly(entry);
        if (_gone) return;
        // Off, a request is dropped unread: it is no one's to grant.
        if (!allowed || request == null) continue;
        if (now.difference(request.askedAt).abs() > PointLimits.requestLife) {
          continue;
        }
        _show(request);
      }
    } on FileSystemException catch (e) {
      _log('pointing inbox not read: ${e.message}');
    } finally {
      _polling = false;
    }
  }

  /// The companion tells the assistant to ask for the window when this is
  /// stale, so it is renewed only while the link is on and taken away when
  /// it goes off.
  Future<void> _keepAlive(PointFiles files, DateTime now) async {
    if (_linkOn) {
      if (_aliveAt != null && now.difference(_aliveAt!) < _renewAlive) return;
      _aliveAt = now;
      await files.markAlive(now);
    } else if (_aliveAt != null) {
      _aliveAt = null;
      await deleteQuietly(files.alive);
    }
  }

  void _show(PointRequest r) {
    final items = linkItemsOf(ref, r.clips);
    final urls = [
      for (final id in r.clips)
        if (items[id] case final item?) item.canonicalUrl,
    ];
    if (urls.length < r.clips.length) {
      _log('pointing at clips outside the link scope: some dropped');
    }
    if (urls.isEmpty) return;
    state = PointedClips(
      urls: urls,
      serial: ++_serial,
      assistant: switch (r.assistant) {
        final String who => shownAssistant(who),
        null => null,
      },
    );
  }

  void _log(String message) {
    if (_gone) return;
    unawaited(
      ref.read(loggerProvider).log(message, level: LogLevel.warn, tag: 'link'),
    );
  }
}
