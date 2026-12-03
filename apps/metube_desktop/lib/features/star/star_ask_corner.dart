import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/star_data.dart';
import '../../di.dart';
import '../../identity.dart';
import '../../shell/shell_metrics.dart';
import '../../shell/shell_state.dart';
import '../library/selection.dart';
import '../listening/listening_room.dart';

/// **The star question on the computer: a small card in the library's far
/// corner**, above the player bar. It covers nothing being used: the
/// library goes on working beside it, and it is never put over a dialog,
/// in full screen, in the listening room or in the small window, where
/// the library is not in front. It steps aside while clips are chosen,
/// whose bar takes the same foot of the page.
///
/// The cross and Esc close it as "Maybe later". A star or "Don't show this
/// again" ends it; [StarAsk] decides when it is due.
class StarAskCorner extends ConsumerStatefulWidget {
  const StarAskCorner({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<StarAskCorner> createState() => _StarAskCornerState();
}

class _StarAskCornerState extends ConsumerState<StarAskCorner> {
  bool _shown = false;
  bool _looking = false;

  @override
  void initState() {
    super.initState();
    // Beside the focus system, as the window's other keys are read: the
    // card never takes the focus from the library to hear its Esc.
    HardwareKeyboard.instance.addHandler(_key);
    ref.listenManual(
      finishedCountedProvider,
      (_, _) => unawaited(_look()),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    super.dispose();
  }

  Future<void> _look() async {
    if (_shown || _looking) return;
    _looking = true;
    try {
      final ask = ref.read(starAskProvider);
      if (!await ask.isDue() || !mounted) return;
      // Not under a dialog: the question waits for the library to be in
      // front again.
      if (!_inFront()) return;
      setState(() => _shown = true);
      await ask.shown();
    } on Object catch (fault) {
      // A store that cannot be read is "not now", never an error.
      logStarFault(() => ref.read(loggerProvider), fault);
    } finally {
      _looking = false;
    }
  }

  void _close() {
    if (mounted) setState(() => _shown = false);
  }

  /// Whether nothing stands over the library: the window is neither the
  /// full screen, the small card nor the listening room; the library's
  /// page is the top of the shell's navigator, and the shell the top of
  /// the window's, where the dialogs open.
  bool _inFront() {
    final controls = ref.read(windowControlsProvider);
    if (controls.fullScreen.value || controls.mini.value) return false;
    if (ref.read(listeningProvider)) return false;
    BuildContext? at = context;
    while (at != null) {
      if (ModalRoute.of(at)?.isCurrent == false) return false;
      at = at.findAncestorStateOfType<NavigatorState>()?.context;
    }
    return true;
  }

  bool _key(KeyEvent event) {
    if (!_shown || event is! KeyDownEvent) return false;
    if (event.logicalKey != LogicalKeyboardKey.escape) return false;
    final focused = FocusManager.instance.primaryFocus?.context;
    // A text field keeps its own Esc, and so does a choice of clips, whose
    // Esc clears it; a dialog or a room over the library has its own too.
    if (focused?.findAncestorWidgetOfExactType<EditableText>() != null ||
        focused?.widget is EditableText ||
        ref.read(librarySelectionProvider).urls.isNotEmpty ||
        !_inFront()) {
      return false;
    }
    _close();
    return true;
  }

  void _open(String url, {bool end = false}) {
    unawaited(ref.read(starPageOpenerProvider)(url));
    if (end) unawaited(ref.read(starAskProvider).end());
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final choosing = ref.watch(librarySelectionProvider).urls.isNotEmpty;
    return Stack(
      children: [
        widget.child,
        // The whole page's box, so the card has the page's height to fit
        // in at the largest text; only the card itself takes the mouse.
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(MTSpace.lg),
            child: Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: AnimatedSwitcher(
                duration: mtMotionDuration(context, MTMotion.medium),
                reverseDuration: mtMotionDuration(context, MTMotion.leave),
                switchInCurve: MTMotion.entrance,
                switchOutCurve: MTMotion.exit,
                child: _shown && !choosing
                    ? _card(context)
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context) {
    final theme = MTThemeX.of(context);
    final p = theme.palette;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MTCorners.desktop.dialog),
      side: BorderSide(color: p.line2, width: theme.hairline),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape, shadows: MTShadow.float),
      child: Material(
        color: p.card,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: EmberShellSize.starCard),
          // It scrolls rather than overflow in the smallest window at the
          // largest text.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              MTSpace.lg,
              MTSpace.sm,
              MTSpace.lg,
              MTSpace.md,
            ),
            child: MTStarAsk(
              card: true,
              appName: EmberIdentity.displayName,
              onStar: () => _open(StarAsk.repoUrl, end: true),
              onIdeas: () => _open(StarAsk.ideasUrl),
              onLater: _close,
              onNever: () {
                unawaited(ref.read(starAskProvider).end());
                _close();
              },
            ),
          ),
        ),
      ),
    );
  }
}
