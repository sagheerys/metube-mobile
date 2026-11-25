import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/privacy_data.dart';
import '../../data/ai/provider_data.dart';
import '../../data/ai/translate_data.dart';
import '../../data/ai/translate_jobs.dart';
import '../../data/library_data.dart';
import '../../shell/ember_dialog.dart';
import '../../shell/shell_metrics.dart';
import '../ai/ai_failure_text.dart';
import '../settings/provider/provider_usage.dart';

/// "Translate into": the languages [offered], the one offered first on top,
/// each named in itself. Null when closed.
Future<String?> pickTranslationLanguage(
  BuildContext context,
  List<String> offered,
) => showEmberDialog<String>(
  context: context,
  builder: (context) {
    final l = context.mtl;
    return AlertDialog(
      title: Text(l.translateLanguageTitle),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        height: EmberShellSize.smallDialog,
        child: ListView(
          children: [
            for (final code in offered)
              ListTile(
                dense: true,
                title: Text(mtSpokenLanguageName(code)),
                onTap: () => Navigator.of(context).pop(code),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
      ],
    );
  },
);

/// "Translate this clip into …": what it costs, with which model, from
/// which text, and what is sent. Nothing is sent before "Translate"; true
/// when it was pressed.
Future<bool> confirmTranslation(
  BuildContext context,
  String canonicalUrl,
  String to,
) async =>
    await showEmberDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(ask: (canonicalUrl: canonicalUrl, to: to)),
    ) ??
    false;

class _ConfirmDialog extends ConsumerWidget {
  const _ConfirmDialog({required this.ask});

  final TranslateAsk ask;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final estimate = ref.watch(translateEstimateProvider(ask));
    final model = ref.watch(translateModelProvider);
    final failed = ref.watch(translateJobsProvider)[ask.canonicalUrl]?.failure;
    final local =
        ref.watch(aiProviderStateProvider).valueOrNull?.settings?.local ??
        false;
    // A private clip and a provider outside the home: said before the
    // click, and nothing to press.
    final clip = translateClipOf(
      ref.watch(libraryItemsProvider).valueOrNull ?? const [],
      ask.canonicalUrl,
    );
    final refused =
        (ref
                .watch(aiPrivateProvider)
                .valueOrNull
                ?.covers(folder: clip.folder, tags: clip.tags) ??
            false) &&
        !(ref.watch(aiProviderStateProvider).valueOrNull?.settings?.looksHome ??
            false);
    final ready = estimate.valueOrNull;
    final done = ready?.$1.done ?? 0;
    return AlertDialog(
      title: Text(l.translateTitle(mtSpokenLanguageName(ask.to))),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Fact(l.translateFactCost, switch (estimate) {
              AsyncData(value: (final e, _)?) => l.translateCostValue(
                groupedTokens(e.tokens),
              ),
              AsyncError(:final error) =>
                error is AiFailure
                    ? aiFailureTextFor(l, error, local: local)
                    : l.errorGeneric('$error'),
              AsyncData(value: null) => l.translateNoModel,
              _ => l.autoTagsCounting,
            }),
            if (model != null) _Fact(l.translateFactModel, model),
            if (ready case (_, final source))
              _Fact(l.translateFactFrom, from(l, source)),
            _Fact(l.translateFactSent, l.translateSentValue),
            if (ready case (final e, final source) when e.done > 0)
              _Note(
                l.translateDoneBefore('${e.done}', '${source.segments.length}'),
              ),
            if (refused) _Note(l.aiFailPrivateClip, color: p.err),
            if (failed != null)
              _Note(
                l.translateLastFailed(
                  aiFailureTextFor(l, failed, local: local),
                ),
                color: p.err,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: ready == null || refused
              ? null
              : () => Navigator.of(context).pop(true),
          child: Text(done > 0 ? l.translateGoOn : l.translateGo),
        ),
      ],
    );
  }

  static String from(MTLocalizations l, Transcript source) =>
      l.translateFromValue(
        source.machineMade ? l.translateFromSpeech : l.translateFromPlatform,
        mtSpokenLanguageName(source.language),
      );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MTSpace.xxl * 2,
            child: Text(
              label,
              style: text.labelMedium?.copyWith(color: p.ink2),
            ),
          ),
          const SizedBox(width: MTSpace.sm),
          Expanded(child: Text(value, style: text.bodySmall)),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: MTSpace.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: color ?? MTThemeX.of(context).palette.ink2),
    ),
  );
}
