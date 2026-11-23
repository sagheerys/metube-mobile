import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/auto_tags_data.dart';
import '../../../data/ai/provider_data.dart';
import '../../../router.dart';
import '../../ai/ai_failure_text.dart';
import '../assistant/assistant_pane.dart' show LinkHeading;
import '../privacy/ai_off_line.dart';
import '../simple_panes.dart';
import 'provider_dialogs.dart';
import 'provider_disclosure.dart';
import 'provider_limits.dart';
import 'provider_pickers.dart';
import 'provider_usage.dart';
import 'provider_wizard.dart';

/// "Provider": the service the app's own buttons send to. Set up once
/// through the wizard; after that, its key, its test, a model for each job,
/// and what it cost this month.
class ProviderPane extends ConsumerStatefulWidget {
  const ProviderPane({super.key});

  @override
  ConsumerState<ProviderPane> createState() => _ProviderPaneState();
}

class _ProviderPaneState extends ConsumerState<ProviderPane> {
  bool _testing = false;
  AiFailure? _lastFailure;

  AiProviderController get _controller =>
      ref.read(aiProviderStateProvider.notifier);

  Future<void> _test() async {
    setState(() => _testing = true);
    final report = await _controller.test();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _lastFailure = report?.failure;
    });
  }

  Future<void> _change() async {
    if (!await confirmChangeProvider(context) || !mounted) return;
    await _controller.remove();
    if (mounted) await openProviderWizard(context);
  }

  Future<void> _deleteKey(AiTemplate t) async {
    if (await confirmDeleteKey(context, t)) await _controller.deleteKey();
  }

  Future<void> _replaceKey() async {
    final key = await askKey(context);
    if (key != null) await _controller.replaceKey(key);
  }

  Future<void> _pickModel(AiTask task, String? current) async {
    final m = await pickModel(context, current: current);
    if (m == null || m.isEmpty) return;
    await _controller.change((s) => s.copyWith(models: {...s.models, task: m}));
  }

  Future<void> _editContext(int current) async {
    final l = context.mtl;
    final n = await askTokens(
      context,
      title: l.aiContextTitle,
      field: l.aiContextField,
      current: current,
    );
    if (n != null && n > 0) {
      await _controller.change((s) => s.copyWith(contextTokens: n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(aiProviderStateProvider).valueOrNull;
    if (state == null) return const SizedBox.shrink();
    final settings = state.settings;
    if (settings == null) return const _NoProvider();
    return _rows(context, state, settings);
  }

  Widget _rows(
    BuildContext context,
    AiProviderState state,
    AiProviderSettings s,
  ) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final t = s.template;
    final local = s.local;
    final check = s.check;
    final added = MaterialLocalizations.of(context)
        .formatShortMonthDay(s.addedAt);
    final failure = _lastFailure;
    final name = t.custom ? s.endpoint.host : t.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AiOffBanner(),
        Text(l.aiProviderHint, style: text.bodyMedium?.copyWith(color: p.ink2)),
        SettingLine(
          title: l.aiProviderRowProvider,
          // The address as the user typed it, not with the path the
          // request adds.
          value: mtMetaLine([name, s.address]),
          trailing: MTLinkButton(
            label: l.aiProviderChange,
            onPressed: () => unawaited(_change()),
          ),
        ),
        SettingLine(
          title: l.aiProviderRowKey,
          value: state.keySaved
              ? l.aiProviderKeySavedComputer(added)
              : state.missingKey
              ? l.aiProviderKeyMissing
              : l.aiProviderKeyNone,
          hint: state.keySaved
              ? l.aiProviderKeyHint
              : state.missingKey
              ? l.aiProviderKeyMissingHint
              : l.aiProviderKeyNoneHint,
          trailing: Wrap(
            spacing: MTSpace.sm,
            alignment: WrapAlignment.end,
            children: [
              MTLinkButton(
                label: state.keySaved
                    ? l.aiProviderReplaceKey
                    : l.aiProviderAddKey,
                onPressed: () => unawaited(_replaceKey()),
              ),
              if (state.keySaved)
                MTLinkButton(
                  label: l.aiProviderDeleteKey,
                  onPressed: () => unawaited(_deleteKey(t)),
                ),
            ],
          ),
        ),
        SettingLine(
          title: l.aiProviderRowTest,
          value: _testing
              ? l.aiProviderTesting
              : check == null
              ? l.aiProviderTestNever
              : check.passed
              ? l.aiProviderTestPassed(mtTimeAgo(context, check.at))
              : l.aiProviderTestFailed(mtTimeAgo(context, check.at)),
          hint: _testing && local
              ? l.aiProviderTestLoading
              : failure != null
              ? aiFailureTextFor(l, failure, local: local)
              : check != null && check.passed
              ? local
                    ? l.aiProviderCheckSummaryLocal(check.models)
                    : l.aiProviderCheckSummary(check.models)
              : null,
          trailing: _testing
              ? const SizedBox.square(dimension: 18, child: MTSpinner(size: 18))
              : MTLinkButton(
                  label: l.aiProviderTestNow,
                  icon: MTIcons.refresh,
                  // Without its key the test can only fail: ask for it.
                  onPressed: () =>
                      unawaited(state.missingKey ? _replaceKey() : _test()),
                ),
        ),
        SwitchLine(
          title: l.aiProviderLocalOnly,
          hint: s.localOnly && local
              ? l.aiProviderLocalOnlyOn
              : l.aiProviderLocalOnlyHint,
          value: s.localOnly,
          onChanged: (on) =>
              unawaited(_controller.change((x) => x.copyWith(localOnly: on))),
        ),
        const SizedBox(height: MTSpace.lg),
        LinkHeading(l.aiProviderSectionTasks),
        Text(
          l.aiProviderTasksNote,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
        for (final task in AiTask.values)
          SettingLine(
            title: taskName(l, task),
            value: task == AiTask.tags
                ? mtMetaLine([
                    s.models[task] ?? l.aiProviderNoModel,
                    if (ref.watch(autoTagsOnProvider).valueOrNull ?? false)
                      l.autoTagsOnValue
                    else
                      l.autoTagsOffValue,
                  ])
                : s.models[task] ?? l.aiProviderNoModel,
            trailing: Wrap(
              spacing: MTSpace.sm,
              alignment: WrapAlignment.end,
              children: [
                MTLinkButton(
                  label: l.aiProviderEdit,
                  onPressed: () => unawaited(_pickModel(task, s.models[task])),
                ),
                // The tags have a page of their own: the switch, the list
                // and the work under way.
                if (task == AiTask.tags)
                  MTLinkButton(
                    label: l.settings,
                    onPressed: () =>
                        context.go(EmberSettingsPane.autoTags.route),
                  ),
                if (task == AiTask.translation)
                  MTLinkButton(
                    label: l.settings,
                    onPressed: () =>
                        context.go(EmberSettingsPane.translation.route),
                  ),
              ],
            ),
          ),
        if (local)
          SettingLine(
            title: l.aiProviderContext,
            value: l.aiProviderContextValue(
              s.contextTokens ?? AiProviderSettings.localContextDefault,
            ),
            hint: l.aiProviderContextHint,
            trailing: MTLinkButton(
              label: l.aiProviderEdit,
              onPressed: () => unawaited(
                _editContext(
                  s.contextTokens ?? AiProviderSettings.localContextDefault,
                ),
              ),
            ),
          ),
        ProviderUsage(state: state),
        const DailyCapLine(),
        ProviderDisclosure(settings: s),
      ],
    );
  }
}

/// Before any provider: what one is for, the setup, and the way for
/// someone with only a subscription.
class _NoProvider extends StatelessWidget {
  const _NoProvider();

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.aiProviderHint, style: text.bodyMedium?.copyWith(color: p.ink2)),
        const SizedBox(height: MTSpace.lg),
        LinkHeading(l.aiProviderNoneTitle),
        const SizedBox(height: MTSpace.xs),
        Text(l.aiProviderNoneBody, style: text.bodyMedium),
        const SizedBox(height: MTSpace.md),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            icon: const MTIcon(MTIcons.plus, size: 16),
            label: Text(l.aiProviderAdd),
            onPressed: () => unawaited(openProviderWizard(context)),
          ),
        ),
        const SizedBox(height: MTSpace.lg),
        Divider(height: 1, color: p.line),
        const SizedBox(height: MTSpace.md),
        Text(
          l.aiProviderSubscriptionNote,
          style: text.bodySmall?.copyWith(color: p.ink2),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: MTLinkButton(
            label: l.desktopAssistantTitle,
            icon: MTIcons.link,
            onPressed: () => context.go(EmberSettingsPane.assistant.route),
          ),
        ),
      ],
    );
  }
}
