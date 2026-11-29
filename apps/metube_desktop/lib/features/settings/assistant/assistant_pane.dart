import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_assistants.dart';
import '../../../data/link/link_settings.dart';
import '../../../shell/open_web_link.dart';
import '../simple_panes.dart';
import 'assistant_log.dart';
import 'assistant_prepare.dart';
import 'assistant_prepare_switch.dart';
import 'assistant_prompts.dart';
import 'assistant_rows.dart';
import 'assistant_save.dart';
import 'assistant_scope.dart';

/// Where the linking guide lives, for "Linking guide" and "how to restore
/// it".
const linkGuideUrl =
    'https://github.com/sagheerys/metube-mobile/blob/main/docs/MCP-SETUP.md';

/// "Link an assistant (MCP)": lets an assistant on this computer read the
/// clips the user chooses, through the companion beside the app. In order:
/// the switches and the save requests waiting, what the assistant sees,
/// the assistants, the clips it had prepared, what it read.
class AssistantPane extends ConsumerStatefulWidget {
  const AssistantPane({super.key});

  @override
  ConsumerState<AssistantPane> createState() => _AssistantPaneState();
}

class _AssistantPaneState extends ConsumerState<AssistantPane> {
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    // Read afresh on opening: the providers outlive the page, so without
    // this it shows the log, and the assistants, of its last visit.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(assistantStatusProvider);
      _reload();
    });
    // An assistant reads while the page is open; what it read, and whether
    // the companion is still there, show up without leaving the page.
    _refresh = Timer.periodic(const Duration(seconds: 5), (_) => _reload());
  }

  void _reload() {
    ref.invalidate(linkLogProvider);
    ref.invalidate(companionPresentProvider);
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(linkSettingsProvider);
    final present = ref.watch(companionPresentProvider).valueOrNull ?? true;
    final moved = (ref.watch(assistantStatusProvider).valueOrNull ?? const [])
        .where((a) => a.state == LinkState.otherPath)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (settings.on && !present)
          LinkBanner(
            message: l.desktopAssistantGone,
            action: l.desktopAssistantGoneHow,
            icon: MTIcons.external,
            onAction: () => unawaited(openWebLink(linkGuideUrl)),
          )
        else if (settings.on && moved != null)
          LinkBanner(
            message: l.desktopAssistantMoved(assistantName(moved.assistant)),
            action: l.desktopAssistantFix,
            icon: MTIcons.link,
            onAction: () => unawaited(linkWithConfirm(context, ref, moved)),
          ),
        Text(
          settings.on && settings.save
              ? l.desktopAssistantHintSave
              : l.desktopAssistantHint,
          style: text.bodyMedium?.copyWith(color: p.ink2),
        ),
        SwitchLine(
          title: l.desktopAssistantAllow,
          searchId: 'link.allow',
          hint: settings.on
              ? l.desktopAssistantAllowOn
              : l.desktopAssistantAllowOff,
          value: settings.on,
          onChanged: (on) =>
              unawaited(ref.read(linkSettingsProvider.notifier).setOn(on)),
        ),
        if (settings.on) ...[
          const PrepareSwitch(),
          const SaveSwitch(),
          if (settings.save) const PendingSavesSection(),
          const SizedBox(height: MTSpace.lg),
          const LinkScopeSection(),
          const SizedBox(height: MTSpace.lg),
          const AssistantRows(),
          const SizedBox(height: MTSpace.lg),
          const LinkPromptsSection(),
          if (settings.prepare) ...[
            const SizedBox(height: MTSpace.lg),
            const PreparedSection(),
          ],
          const SizedBox(height: MTSpace.lg),
          const AssistantLog(),
        ],
        // Off, the switch's own hairline already closes the page above.
        if (settings.on) ...[
          const SizedBox(height: MTSpace.lg),
          Divider(height: 1, color: p.line),
        ],
        const SizedBox(height: MTSpace.md),
        _FootLine(icon: MTIcons.lock, text: l.desktopAssistantFoot),
        if (settings.on) ...[
          _FootLine(icon: MTIcons.shield, text: l.desktopAssistantRisk),
          _FootLine(icon: MTIcons.info, text: l.desktopAssistantShared),
          _FootLine(icon: MTIcons.code, text: l.desktopAssistantTerminal),
        ],
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: MTLinkButton(
            label: l.desktopAssistantGuide,
            icon: MTIcons.external,
            onPressed: () => unawaited(openWebLink(linkGuideUrl)),
          ),
        ),
      ],
    );
  }
}

/// A heading inside the page ("What the assistant sees").
class LinkHeading extends StatelessWidget {
  const LinkHeading(this.title, {super.key, this.trailing, this.searchId});

  final String title;
  final Widget? trailing;

  /// Its mark in the settings index, for a section that is a setting of
  /// its own (what the assistant sees, the queue).
  final String? searchId;

  @override
  Widget build(BuildContext context) {
    final heading = _heading(context);
    final id = searchId;
    return id == null || id.isEmpty
        ? heading
        : MTSettingFlash(id: id, child: heading);
  }

  Widget _heading(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    // The action beside the heading takes at most its share, so a long
    // label at a large text size wraps rather than spilling out.
    return Semantics(
      header: true,
      child: LinkRowLayout(
        action: trailing,
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: p.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of the page with its action at the far end, the way a setting
/// line holds its control: the action takes at most its share and wraps,
/// so a long label at a large text size never spills out of the window.
class LinkRowLayout extends StatelessWidget {
  const LinkRowLayout({super.key, required this.children, this.action});

  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Row(
      children: [
        ...children,
        if (action case final action?) ...[
          const SizedBox(width: MTSpace.sm),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: box.maxWidth * SettingLine.controlShare,
            ),
            child: action,
          ),
        ],
      ],
    ),
  );
}

/// A warning at the top of the page with the one action that fixes it.
class LinkBanner extends StatelessWidget {
  const LinkBanner({
    super.key,
    required this.message,
    required this.action,
    required this.icon,
    required this.onAction,
  });

  final String message;
  final String action;
  final MTIconData icon;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.accentSoft,
          borderRadius: BorderRadius.circular(MTCorners.desktop.card),
          border: Border.all(color: p.accent.withValues(alpha: 0.4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(MTSpace.md),
          child: LinkRowLayout(
            action: MTLinkButton(
              label: action,
              icon: icon,
              onPressed: onAction,
            ),
            children: [
              MTIcon(MTIcons.alert, color: p.accentInk),
              const SizedBox(width: MTSpace.sm),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: p.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FootLine extends StatelessWidget {
  const _FootLine({required this.icon, required this.text});

  final MTIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MTIcon(icon, size: 14, color: p.ink3),
          const SizedBox(width: MTSpace.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: p.ink3),
            ),
          ),
        ],
      ),
    );
  }
}
