import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_assistants.dart';
import 'assistant_pane.dart';

String assistantName(LinkedAssistant a) => switch (a) {
  LinkedAssistant.claudeDesktop => 'Claude Desktop',
  LinkedAssistant.lmStudio => 'LM Studio',
};

/// "Assistants on this computer": the ones the page links by itself, then
/// Claude Code (a command to run) and any other assistant (the setup text
/// to paste).
class AssistantRows extends ConsumerWidget {
  const AssistantRows({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final rows = ref.watch(assistantStatusProvider).valueOrNull ?? const [];
    final exe = ref.watch(companionExeProvider)?.path;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(l.desktopAssistants, searchId: 'link.assistants'),
        const SizedBox(height: MTSpace.xs),
        for (final a in rows) _LinkableRow(status: a),
        _Row(
          icon: MTIcons.code,
          name: 'Claude Code',
          status: l.desktopAssistantCodeHint,
          action: MTLinkButton(
            label: l.desktopAssistantCopyCommand,
            icon: MTIcons.copy,
            onPressed: exe == null
                ? null
                : () => unawaited(_copy(context, claudeCodeCommand(exe))),
          ),
        ),
        _Row(
          icon: MTIcons.copy,
          name: l.desktopAssistantOther,
          status: l.desktopAssistantOtherHint,
          action: MTLinkButton(
            label: l.desktopAssistantCopySetup,
            icon: MTIcons.copy,
            onPressed: exe == null
                ? null
                : () => unawaited(_copy(context, setupText(exe))),
          ),
        ),
        const SizedBox(height: MTSpace.xs),
        Text(
          l.desktopAssistantRestart,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}

/// Claude Code adds a server with its own command; its settings file is
/// shared with everything else it remembers, so the page does not edit it.
String claudeCodeCommand(String exe) =>
    'claude mcp add --scope user $linkServerName -- "$exe"';

Future<void> _copy(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    showMTNotice(
      context,
      message: context.mtl.copiedToClipboard,
      icon: MTIcons.copy,
    );
  }
}

class _LinkableRow extends ConsumerWidget {
  const _LinkableRow({required this.status});

  final AssistantStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final a = status.assistant;
    final local = a == LinkedAssistant.lmStudio;
    final line = switch (status.state) {
      LinkState.linked => l.desktopAssistantLinked,
      LinkState.otherPath => l.desktopAssistantOldPlace,
      LinkState.unreadable => l.desktopAssistantUnreadable,
      LinkState.notLinked when !status.installed =>
        l.desktopAssistantNotInstalled,
      LinkState.notLinked => l.desktopAssistantNotLinked,
    };
    final action = switch (status.state) {
      LinkState.linked => MTLinkButton(
        label: l.desktopAssistantUnlink,
        icon: MTIcons.linkOff,
        onPressed: () => unawaited(_unlink(context, ref)),
      ),
      LinkState.otherPath => MTLinkButton(
        label: l.desktopAssistantFix,
        icon: MTIcons.link,
        onPressed: () => unawaited(linkWithConfirm(context, ref, status)),
      ),
      // Nothing to link until the assistant is installed: its line says so.
      LinkState.unreadable => null,
      LinkState.notLinked when !status.installed => null,
      LinkState.notLinked => MTLinkButton(
        label: l.desktopAssistantLink,
        icon: MTIcons.link,
        onPressed: () => unawaited(linkWithConfirm(context, ref, status)),
      ),
    };
    return _Row(
      icon: local ? MTIcons.bolt : MTIcons.monitor,
      name: assistantName(a),
      status: local ? mtMetaLine([line, l.desktopAssistantLocalModel]) : line,
      linked: status.state == LinkState.linked,
      action: action,
    );
  }

  Future<void> _unlink(BuildContext context, WidgetRef ref) async {
    try {
      await setAssistantLinked(ref, status, linked: false);
    } on Exception {
      if (context.mounted) _failed(context);
    }
  }
}

/// Shows what will be written and where, then links on "Link". Nothing is
/// written before the user agrees.
Future<void> linkWithConfirm(
  BuildContext context,
  WidgetRef ref,
  AssistantStatus status,
) async {
  final l = context.mtl;
  final exe = ref.read(companionExeProvider)?.path;
  final place = status.place;
  if (exe == null || place == null) return;
  final name = assistantName(status.assistant);
  final ok = await showMTConfirm(
    context,
    title: l.desktopAssistantDialogTitle(name),
    message:
        '${l.desktopAssistantDialogBody(name)}\n'
        '${l.desktopAssistantDialogAfter(name)}',
    confirmLabel: l.desktopAssistantLink,
    cancelLabel: l.cancel,
    preview: _SetupPreview(place: place, exe: exe),
  );
  if (!ok || !context.mounted) return;
  try {
    await setAssistantLinked(ref, status, linked: true);
  } on SetupRefused {
    if (context.mounted) _failed(context, refused: true);
  } on FileSystemException {
    if (context.mounted) _failed(context);
  }
}

void _failed(BuildContext context, {bool refused = false}) => showMTNotice(
  context,
  message: refused
      ? context.mtl.desktopAssistantRefused
      : context.mtl.desktopAssistantNotWritten,
  kind: MTNoticeKind.failed,
);

class _SetupPreview extends StatelessWidget {
  const _SetupPreview({required this.place, required this.exe});

  final AssistantPlace place;
  final String exe;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final mono = text.bodySmall?.copyWith(color: p.ink, fontFamily: 'Consolas');
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${context.mtl.desktopAssistantDialogFile}: ${place.settings.path}',
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
          const SizedBox(height: MTSpace.xs),
          DecoratedBox(
            decoration: BoxDecoration(
              color: p.cardAlt,
              borderRadius: BorderRadius.circular(MTCorners.desktop.box),
            ),
            child: Padding(
              padding: const EdgeInsets.all(MTSpace.sm),
              child: SelectableText(
                setupText(exe, shape: place.shape),
                style: mono,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.name,
    required this.status,
    this.action,
    this.linked = false,
  });

  final MTIconData icon;
  final String name;
  final String status;
  final Widget? action;
  final bool linked;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: p.line,
            width: MTThemeX.of(context).hairline,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
        child: LinkRowLayout(
          action: action,
          children: [
            MTIcon(icon, color: p.ink2),
            const SizedBox(width: MTSpace.md),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      textDirection: TextDirection.ltr,
                      style: text.bodyMedium?.copyWith(color: p.ink),
                    ),
                    Row(
                      children: [
                        if (linked) ...[
                          SizedBox.square(
                            dimension: 7,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: p.ok,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: MTSpace.xs),
                        ],
                        Flexible(
                          child: Text(
                            status,
                            style: text.labelSmall?.copyWith(color: p.ink3),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
