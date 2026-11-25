import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import 'ai_failure_text.dart';
import 'privacy_data.dart';
import 'provider_data.dart';
import 'provider_parts.dart' show groupedTokens;
import 'translate_data.dart';
import 'translate_jobs.dart';

/// "Translate into": the language offered first, "another language", and
/// what it costs, then "Translate". Nothing is sent before it is pressed;
/// once the translation is whole, [added] is told it. [to] picks the
/// language at the start, as "continue" does.
Future<void> askTranslation(
  BuildContext context,
  WidgetRef ref, {
  required String canonicalUrl,
  required String title,
  required List<Transcript> kept,
  ValueChanged<Transcript>? added,
  String? to,
}) async {
  final targets = translationTargets(kept);
  final source = translationSource(kept);
  if (targets.isEmpty || source == null) return;
  final first = ref.read(translateFirstLanguageProvider);
  final chosen = await showMTSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => TranslateAskSheet(
      url: canonicalUrl,
      targets: targets,
      first: targets.contains(first) ? first : null,
      start: to ?? (targets.contains(first) ? first : targets.first),
    ),
  );
  if (chosen == null) return;
  final done = await ref
      .read(translateJobsProvider.notifier)
      .start(
        clip: translateClipOf(
          ref.read(libraryItemsProvider).valueOrNull ?? const [],
          canonicalUrl,
        ),
        title: title,
        source: source,
        to: chosen,
      );
  if (done != null) added?.call(done);
}

/// Every language [offered], each named in itself; null when closed.
Future<String?> pickTranslationLanguage(
  BuildContext context,
  List<String> offered,
) => showMTSheet<String>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  builder: (sheet) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.6,
    maxChildSize: 0.9,
    builder: (sheet, scroll) => ListView(
      controller: scroll,
      padding: EdgeInsets.fromLTRB(
        MTSpace.xl,
        MTSpace.lg,
        MTSpace.xl,
        mtSheetBottomPad(sheet),
      ),
      children: [
        Text(
          sheet.mtl.translateLanguageTitle,
          style: Theme.of(sheet).textTheme.titleMedium,
        ),
        for (final code in offered)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(mtSpokenLanguageName(code)),
            onTap: () => Navigator.of(sheet).pop(code),
          ),
      ],
    ),
  ),
);

/// The body of "Translate into": the languages, the cost, "Translate".
class TranslateAskSheet extends ConsumerStatefulWidget {
  const TranslateAskSheet({
    super.key,
    required this.url,
    required this.targets,
    required this.first,
    required this.start,
  });

  final String url;
  final List<String> targets;

  /// The language offered first, when the clip has no text in it.
  final String? first;
  final String start;

  @override
  ConsumerState<TranslateAskSheet> createState() => TranslateAskSheetState();
}

class TranslateAskSheetState extends ConsumerState<TranslateAskSheet> {
  late String _to = widget.start;

  Future<void> _other() async {
    final code = await pickTranslationLanguage(context, widget.targets);
    if (code != null && mounted) setState(() => _to = code);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final estimate = ref.watch(
      translateEstimateProvider((canonicalUrl: widget.url, to: _to)),
    );
    final model = ref.watch(translateModelProvider);
    final local =
        ref.watch(aiProviderStateProvider).valueOrNull?.settings?.local ??
        false;
    final failed = ref.watch(translateJobsProvider)[widget.url]?.failure;
    // A private clip and a provider outside the home: said before the
    // tap, and nothing to press.
    final clip = translateClipOf(
      ref.watch(libraryItemsProvider).valueOrNull ?? const [],
      widget.url,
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
    final other = _to != widget.first;
    Widget row(String title, String? hint, bool on, VoidCallback tap) =>
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          subtitle: hint == null ? null : Text(hint, style: text.bodySmall),
          trailing: on ? MTIcon(MTIcons.check, color: p.accent) : null,
          onTap: tap,
        );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        MTSpace.xl,
        MTSpace.lg,
        MTSpace.xl,
        mtSheetBottomPad(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.translateLanguageTitle, style: text.titleMedium),
          const SizedBox(height: MTSpace.sm),
          if (widget.first case final first?)
            row(
              mtSpokenLanguageName(first),
              l.translateInterface,
              !other,
              () => setState(() => _to = first),
            ),
          row(
            other ? mtSpokenLanguageName(_to) : l.translateOther,
            other ? l.translateOther : null,
            other,
            () => _other(),
          ),
          const SizedBox(height: MTSpace.md),
          DecoratedBox(
            decoration: BoxDecoration(
              color: p.bg,
              borderRadius: BorderRadius.circular(MTRadius.card),
            ),
            child: Padding(
              padding: const EdgeInsets.all(MTSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(switch (estimate) {
                    // Two lines, as the cost and the model read at a
                    // glance: one sentence broke the model's name.
                    AsyncData(value: (final e, _)?) => mtMetaLine([
                      l.translateTokens(groupedTokens(e.tokens)),
                      if (model != null) mtLtrRun(model),
                    ]),
                    AsyncError(:final error) =>
                      error is AiFailure
                          ? aiFailureTextFor(l, error, local: local)
                          : l.errorGeneric('$error'),
                    AsyncData(value: null) => l.translateNoModel,
                    _ => l.autoTagsCounting,
                  }, style: text.bodySmall),
                  if (ready != null)
                    Text(
                      l.aiTaskTranslationCost,
                      style: text.bodySmall?.copyWith(color: p.ink2),
                    ),
                  if (ready case (final e, final source) when e.done > 0)
                    Text(
                      l.translateDoneBefore(
                        '${e.done}',
                        '${source.segments.length}',
                      ),
                      style: text.bodySmall?.copyWith(color: p.ink2),
                    ),
                  if (refused)
                    Text(
                      l.aiFailPrivateClip,
                      style: text.bodySmall?.copyWith(color: p.err),
                    ),
                  if (failed != null)
                    Text(
                      l.translateLastFailed(
                        aiFailureTextFor(l, failed, local: local),
                      ),
                      style: text.bodySmall?.copyWith(color: p.err),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: MTSpace.lg),
          FilledButton(
            onPressed: ready == null || refused
                ? null
                : () => Navigator.of(context).pop(_to),
            child: Text(
              (ready?.$1.done ?? 0) > 0 ? l.translateGoOn : l.translateGo,
            ),
          ),
        ],
      ),
    );
  }
}
