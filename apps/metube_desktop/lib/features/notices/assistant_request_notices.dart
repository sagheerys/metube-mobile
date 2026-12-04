import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/privacy_data.dart';
import '../../data/link/link_settings.dart';
import '../../data/link/save_pending.dart';
import '../../data/link/save_requests_data.dart';
import '../../data/link/save_waiting.dart';
import '../../data/notices.dart';
import '../../router.dart';
import '../settings/assistant/assistant_save.dart' show pendingTitle;

/// A Windows notification when a linked assistant leaves a save request
/// while the window is away: "Claude Desktop asks you to approve", with
/// what it asks for. A click brings the window to the link page, where the
/// request waits. In front, the bar at the top of the window says it.
///
/// Each request is told once. Nothing is told while the link or saving is
/// off or all AI is stopped: the requests are dropped unread then.
class AssistantRequestNotices extends ConsumerStatefulWidget {
  const AssistantRequestNotices({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AssistantRequestNotices> createState() =>
      _AssistantRequestNoticesState();
}

class _AssistantRequestNoticesState
    extends ConsumerState<AssistantRequestNotices> {
  final _told = <String>{};

  @override
  void initState() {
    super.initState();
    _told.addAll([for (final s in ref.read(pendingSavesProvider)) s.id]);
    ref.listenManual(pendingSavesProvider, (_, now) => _onSaves(now));
  }

  bool get _allowed {
    final s = ref.read(linkSettingsProvider);
    return s.on && s.save && !ref.read(aiOffProvider);
  }

  void _onSaves(List<PendingSave> now) {
    final fresh = [
      for (final s in now)
        if (!_told.contains(s.id)) s,
    ];
    _told
      ..retainAll({for (final s in now) s.id})
      ..addAll([for (final s in fresh) s.id]);
    if (fresh.isNotEmpty && _allowed) unawaited(_tell(fresh));
  }

  Future<void> _tell(List<PendingSave> fresh) async {
    if (await ref.read(windowInFrontProvider)() || !mounted) return;
    final l = context.mtl;
    final who = askedBy(fresh);
    await ref
        .read(noticePortProvider)
        .show(
          EmberNotice(
            title: who == null
                ? l.desktopAssistantAskNoticeAny
                : l.desktopAssistantAskNotice(who),
            body: fresh.length == 1
                ? pendingTitle(l, fresh.single)
                : l.desktopAssistantAskNoticeMany(fresh.length),
            onClick: () => unawaited(_open()),
          ),
        );
  }

  Future<void> _open() async {
    await ref.read(bringWindowBackProvider)();
    if (!mounted) return;
    ref.read(seenSavesProvider.notifier).see([
      for (final s in ref.read(pendingSavesProvider)) s.id,
    ]);
    GoRouter.of(context).go(EmberSettingsPane.assistant.route);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
