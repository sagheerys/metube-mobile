import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'provider_data.dart';
import 'provider_wizard_end.dart';
import 'provider_wizard_steps.dart';

/// Opens the setup as a page of its own: five steps, nothing saved before
/// the last.
/// Over the whole screen, tabs included: a setup is a task of its own.
Future<void> openProviderWizard(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const ProviderWizard()));

/// What the setup has gathered so far.
final class WizardDraft {
  AiTemplate? template;
  String address = '';
  String key = '';
  AiConnectionReport? report;
  bool testing = false;
  final models = <AiTask, String>{};

  bool get local => template?.local ?? false;
  bool get custom => template?.custom ?? false;
  bool get needsAddress => local || custom;

  AiProviderSettings settings() => AiProviderSettings(
    templateId: template!.id,
    address: needsAddress ? address.trim() : template!.address,
    addedAt: DateTime.now(),
    models: Map.of(models),
    contextTokens: local ? AiProviderSettings.localContextDefault : null,
    // A program on the home network starts held to it.
    localOnly: local,
  );
}

class ProviderWizard extends ConsumerStatefulWidget {
  const ProviderWizard({super.key});

  static const steps = 5;

  @override
  ConsumerState<ProviderWizard> createState() => _ProviderWizardState();
}

class _ProviderWizardState extends ConsumerState<ProviderWizard> {
  final _draft = WizardDraft();
  final _key = TextEditingController();
  final _address = TextEditingController();
  int _step = 1;
  String? _addressProblem;

  @override
  void dispose() {
    _key.dispose();
    _address.dispose();
    super.dispose();
  }

  bool get _canGoOn => switch (_step) {
    1 => _draft.template != null,
    2 =>
      _draft.needsAddress
          ? _address.text.trim().isNotEmpty
          : !AiSecret(_key.text).isEmpty,
    3 => _draft.report?.passed ?? false,
    4 => AiTask.chosenAtSetup.every((t) => (_draft.models[t] ?? '').isNotEmpty),
    _ => true,
  };

  void _choose(AiTemplate t) => setState(() {
    _draft
      ..template = t
      ..report = null;
    // On the phone a program on the network is never at localhost.
    _address.text = '';
  });

  bool _checkAddress() {
    _draft
      ..address = _address.text
      ..key = _key.text;
    if (!_draft.needsAddress) return true;
    try {
      _draft.settings().endpoint;
      setState(() => _addressProblem = null);
      return true;
    } on AiAddressError catch (e) {
      final l = context.mtl;
      setState(
        () => _addressProblem = e.problem == AiAddressProblem.query
            ? l.aiWizardAddressQuery
            : l.aiWizardAddressBad,
      );
      return false;
    }
  }

  Future<void> _next() async {
    if (_step == 2 && !_checkAddress()) return;
    if (_step == ProviderWizard.steps) return _finish();
    setState(() => _step++);
    if (_step == 3) await _test();
  }

  Future<void> _test() async {
    setState(() {
      _draft
        ..testing = true
        ..report = null;
    });
    final provider = await ref
        .read(aiProviderStateProvider.notifier)
        .provider(settings: _draft.settings(), key: AiSecret(_draft.key));
    final report = provider == null
        ? null
        : await testConnection(
            provider,
            model: _draft.template?.models[AiTask.summary],
          );
    if (!mounted) return;
    setState(() {
      _draft
        ..testing = false
        ..report = report;
      if (report != null) _suggest(report);
    });
  }

  void _suggest(AiConnectionReport report) {
    final ids = report.models.map((m) => m.id).toSet();
    for (final task in AiTask.values) {
      final suggested = _draft.template?.models[task];
      _draft.models[task] =
          suggested != null && (ids.isEmpty || ids.contains(suggested))
          ? suggested
          : ids.isEmpty
          ? ''
          : report.models.first.id;
    }
    // Not chosen in the setup: the template's own model for questions when
    // it is on offer, otherwise none, and questions follow the summary's.
    final ask = _draft.template?.models[AiTask.questions];
    if (ask == null || (ids.isNotEmpty && !ids.contains(ask))) {
      _draft.models.remove(AiTask.questions);
    }
  }

  Future<void> _finish() async {
    final key = AiSecret(_draft.key);
    await ref
        .read(aiProviderStateProvider.notifier)
        .add(
          _draft.settings().copyWith(
            check: AiCheck(
              at: DateTime.now(),
              passed: true,
              models: _draft.report?.models.length ?? 0,
              structured: true,
            ),
          ),
          key: key.isEmpty ? null : key,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final title = switch (_step) {
      1 => l.aiWizardChooseTitle,
      2 => _draft.needsAddress ? l.aiWizardAddressTitle : l.aiWizardKeyTitle,
      3 => l.aiWizardTestTitle,
      4 => l.aiWizardModelsTitle,
      _ => l.aiWizardDisclosureTitle,
    };
    final body = switch (_step) {
      1 => ChooseStep(chosen: _draft.template, onChoose: _choose),
      2 when _draft.needsAddress => AddressStep(
        address: _address,
        proxyKey: _key,
        local: _draft.local,
        problem: _addressProblem,
        onChanged: () => setState(() {}),
      ),
      2 => KeyStep(
        template: _draft.template!,
        controller: _key,
        onChanged: () => setState(() {}),
      ),
      3 => TestStep(draft: _draft, onRetest: () => unawaited(_test())),
      4 => ModelsStep(draft: _draft, onChanged: () => setState(() {})),
      _ => DisclosureStep(settings: _draft.settings()),
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.aiWizardTitle)),
      body: MTReadableWidth(
        child: ListView(
          // Each step opens at its top, not where the last one was left.
          key: ValueKey(_step),
          padding: const EdgeInsets.all(MTSpace.pagePad),
          children: [
            Text(
              l.aiWizardStep(_step, ProviderWizard.steps),
              style: text.labelSmall?.copyWith(color: p.ink3),
            ),
            Text(title, style: text.titleLarge),
            const SizedBox(height: MTSpace.md),
            body,
          ],
        ),
      ),
      // The phone's own buttons can sit under this bar; SafeArea keeps it
      // above them.
      bottomNavigationBar: SafeArea(
        // As wide as the steps above it: on a tablet a bar across the
        // whole screen sat apart from what it acts on.
        child: MTReadableWidth(
          child: Padding(
            padding: const EdgeInsets.all(MTSpace.md),
            child: Row(
              children: [
                if (_step > 1)
                  TextButton(
                    onPressed: _draft.testing
                        ? null
                        : () => setState(() => _step--),
                    child: Text(l.aiWizardBack),
                  ),
                const SizedBox(width: MTSpace.sm),
                // The main action takes the rest of the row: shared with a
                // spacer, a long label at a large text size broke into a
                // column of single words that pushed the page out of view.
                Expanded(
                  child: FilledButton(
                    onPressed: _canGoOn && !_draft.testing
                        ? () => unawaited(_next())
                        : null,
                    child: Text(switch (_step) {
                      2 => l.aiWizardTestButton,
                      ProviderWizard.steps =>
                        _draft.local ? l.aiWizardAddLocal : l.aiWizardAgree,
                      _ => l.aiWizardNext,
                    }, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
