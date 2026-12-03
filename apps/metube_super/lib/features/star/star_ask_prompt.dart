import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../shared/open_web_link.dart';

/// The app as the question names it: a product name, the same in every
/// language.
const starAskAppName = 'MeTube Super';

/// When a star may be asked for, kept in the same store as the settings.
final starAskProvider = Provider<StarAsk>(
  (ref) => StarAsk(
    store: ref.watch(keyValueStoreProvider),
    mutex: ref.watch(prefsMutexProvider),
  ),
);

/// Opens one of the question's two pages in the browser.
final starPageOpenerProvider = Provider<Future<void> Function(String url)>(
  (ref) => openWebLink,
);

/// Goes up by one after each finished download is counted, so the library
/// checks again whether the question is due.
final finishedCountedProvider = StateProvider<int>((ref) => 0);

/// **Counts each download as it finishes**, for the star question alone.
///
/// A finished download here is one this app sent and the server completed:
/// the engine holds only what was added from this phone, so what another
/// device or a followed channel brought to the server is not counted, nor
/// is a copy saved for offline. Each task is counted once, by its id,
/// however many times the list is broadcast after it ends.
final starCountingProvider = Provider<void>((ref) {
  final counted = <String>{};
  var alive = true;
  ref.onDispose(() => alive = false);

  // Never an error: a count that cannot be kept only puts the question
  // off, and must not reach the download it follows.
  Future<void> count() async {
    try {
      await ref.read(starAskProvider).countFinished();
      if (alive) ref.read(finishedCountedProvider.notifier).state++;
    } on Object catch (fault) {
      if (alive) _logFault(() => ref.read(loggerProvider), fault);
    }
  }

  ref.listen<AsyncValue<List<DownloadTask>>>(engineTasksProvider, (_, next) {
    for (final task in next.valueOrNull ?? const <DownloadTask>[]) {
      if (task.phase != TaskPhase.completed || !counted.add(task.id)) continue;
      unawaited(count());
    }
  });
});

/// A fault in the question only puts it off: it is written to the log and
/// goes no further. The logging is defensive too, since a missing log
/// must not turn a fault nobody sees into one somebody does.
void _logFault(MTLogger Function() logger, Object fault) {
  try {
    unawaited(logger().error('star question failed', cause: fault, tag: 'ui'));
  } on Object {
    return;
  }
}

/// **The star question on the phone: a sheet over the library**, once the
/// third download has finished, and never over anything else: not over
/// another sheet or a player, not on another tab, not while the app is
/// behind another. It waits a moment, so that the clip just arrived is
/// seen lit in the library first.
///
/// A download often ends while the app is away, so coming back to the app
/// looks again. Swiped away, it is "Maybe later". A star or "Don't show
/// this again" ends it; [StarAsk] decides when it is due.
class StarAskPrompt extends ConsumerStatefulWidget {
  const StarAskPrompt({super.key, required this.child});

  final Widget child;

  /// How long the library is left to itself after a download arrives.
  static const settle = Duration(seconds: 2);

  @override
  ConsumerState<StarAskPrompt> createState() => _StarAskPromptState();
}

class _StarAskPromptState extends ConsumerState<StarAskPrompt>
    with WidgetsBindingObserver {
  bool _busy = false;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Built now, so no download ends before the count is listening.
    ref.read(starCountingProvider);
    ref.listenManual(finishedCountedProvider, (_, _) => unawaited(_soon()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_soon());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wait?.cancel();
    super.dispose();
  }

  /// Whether the question is due, and never an error: a store that cannot
  /// be read is "not now".
  Future<bool> _due() async {
    try {
      return await ref.read(starAskProvider).isDue();
    } on Object catch (fault) {
      if (mounted) _logFault(() => ref.read(loggerProvider), fault);
      return false;
    }
  }

  /// Starts the wait only when there is something to ask, so a download
  /// that ends long before the third leaves nothing ticking.
  Future<void> _soon() async {
    if (!await _due() || !mounted) return;
    _wait?.cancel();
    _wait = Timer(StarAskPrompt.settle, () => unawaited(_look()));
  }

  /// Whether the library is what the user is looking at: the app in front,
  /// nothing above the shell, the library's own tab, nothing over it.
  bool _inFront() {
    final life = WidgetsBinding.instance.lifecycleState;
    if (life != null && life != AppLifecycleState.resumed) return false;
    if (MTRouteDepth.depth.value != 0) return false;
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    final here = GoRouter.maybeOf(context)?.routerDelegate.currentConfiguration;
    return here?.uri.path == '/';
  }

  Future<void> _look() async {
    if (_busy || !mounted) return;
    _busy = true;
    try {
      // Read before the sheet: its answer may come after this is gone.
      final ask = ref.read(starAskProvider);
      final open = ref.read(starPageOpenerProvider);
      if (!await _due() || !mounted || !_inFront()) return;
      _note();
      // Opened in the same breath as the look, then noted: nothing can
      // slip over the library between the two.
      final answering = showMTStarAskSheet(context, appName: starAskAppName);
      await ask.shown();
      switch (await answering) {
        case MTStarAnswer.star:
          unawaited(open(StarAsk.repoUrl));
          await ask.end();
        case MTStarAnswer.ideas:
          unawaited(open(StarAsk.ideasUrl));
        case MTStarAnswer.never:
          await ask.end();
        case null:
          break;
      }
    } finally {
      _busy = false;
    }
  }

  /// Logged because it opens by itself, perhaps as a share arrives. The
  /// logging is defensive: a missing log file must not stop the question.
  void _note() {
    try {
      unawaited(ref.read(loggerProvider).log('star question shown', tag: 'ui'));
    } on Object {
      return;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
