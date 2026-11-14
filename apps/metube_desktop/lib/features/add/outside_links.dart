import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/incoming_links.dart';
import '../../data/library_data.dart';
import '../palette/command_palette.dart';
import 'add_dialog.dart';

/// Links from outside the window (a `metube://` link, a copied link the
/// user chose to add) each open the add dialog, **one at a time**: the next
/// waits for the one before to close, rather than a pile of dialogs one
/// over another, and none is lost. A linked assistant's `metube://open`
/// link plays its clip instead.
class OutsideLinks extends ConsumerStatefulWidget {
  const OutsideLinks({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<OutsideLinks> createState() => _OutsideLinksState();
}

class _OutsideLinksState extends ConsumerState<OutsideLinks> {
  late final IncomingLinks _incoming;
  final _waiting = <String>[];
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _incoming = ref.read(incomingLinksProvider);
    // Once there is a window to show the dialog in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _incoming.listen(_arrived);
    });
  }

  @override
  void dispose() {
    _incoming.cancel();
    super.dispose();
  }

  void _arrived(String text) {
    _waiting.add(text);
    if (!_showing) unawaited(_showAll());
  }

  Future<void> _showAll() async {
    _showing = true;
    while (_waiting.isNotEmpty && mounted) {
      final text = _waiting.removeAt(0);
      if (clipMomentFromProtocol(text) case final moment?) {
        await _play(moment);
      } else if (mounted) {
        await openAddDialog(context, text: text);
      }
    }
    _showing = false;
  }

  /// A linked assistant's "open in MeTube" link: the clip whose snapshot id
  /// it names, from the second it names.
  Future<void> _play(ClipMoment moment) async {
    final router = GoRouter.of(context);
    final items = await ref.read(libraryItemsProvider.future);
    if (!mounted) return;
    final item = items
        .where((i) => clipIdFor(i.canonicalUrl) == moment.clip)
        .firstOrNull;
    if (item == null) {
      showMTNotice(
        context,
        message: context.mtl.desktopAssistantClipMissing,
        kind: MTNoticeKind.failed,
      );
      return;
    }
    await playFromMoment(ref, router, item, moment.at);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
