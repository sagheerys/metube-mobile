import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import 'privacy_data.dart';
import 'provider_data.dart';
import 'provider_parts.dart';

/// How many clips of [items] the [list] sets aside.
int privateCount(Iterable<LibraryItem> items, PrivateList list) =>
    items.where((i) => list.covers(folder: i.topFolder, tags: i.tags)).length;

/// What [c] holds, each kind once, the empty ones left out.
List<String> madeLines(MTLocalizations l, AiMadeCount c) => [
  if (c.summaries > 0) l.aiMadeSummaries(c.summaries),
  if (c.transcriptions > 0) l.aiMadeTranscriptions(c.transcriptions),
  if (c.translations > 0) l.aiMadeTranslations(c.translations),
  if (c.autoTagged > 0) l.aiMadeAutoTagged(c.autoTagged),
  if (c.screenTexts > 0) l.aiMadeScreenTexts(c.screenTexts),
];

String _outcome(MTLocalizations l, String outcome) => switch (outcome) {
  'ok' => l.aiSentDone,
  'cancelled' => l.aiSentCancelled,
  _ => l.aiSentFailed,
};

String _job(MTLocalizations l, String task) =>
    switch (AiTask.values.asNameMap()[task]) {
      final t? => taskName(l, t),
      null when task == 'test' => l.aiSentConnectionTest,
      null => task,
    };

/// The newest sends as rows: the job and the clip by its title, then the
/// time and the tokens, and what it became; with [withHost], where it went.
/// Never what was in it.
List<Widget> sentRows(
  BuildContext context,
  WidgetRef ref, {
  int? limit,
  bool withHost = false,
}) {
  final l = context.mtl;
  final p = MTThemeX.of(context).palette;
  final all = ref.watch(aiSentProvider).valueOrNull ?? const <AiSent>[];
  // Lines of a log, not settings: marked so the settings index's guard
  // knows they were not missed.
  if (all.isEmpty) {
    return [
      MTSettingFlash(
        id: MTSettingFlash.unlisted,
        child: ProviderRow(title: l.aiProviderSentEmpty),
      ),
    ];
  }
  final titles = {
    for (final LibraryItem i
        in ref.watch(libraryItemsProvider).valueOrNull ?? const [])
      i.canonicalUrl: i.title,
  };
  final m = MaterialLocalizations.of(context);
  return [
    for (final s in limit == null ? all : all.take(limit))
      MTSettingFlash(
        id: MTSettingFlash.unlisted,
        child: ProviderRow(
          title: '${_job(l, s.task)} · ${titles[s.clip] ?? s.clip ?? '—'}',
          value: mtMetaLine([
            mtWesternDigits(m.formatShortMonthDay(s.at.toLocal())),
            mtWesternDigits(
              m.formatTimeOfDay(TimeOfDay.fromDateTime(s.at.toLocal())),
            ),
            l.aiProviderSentLine(_job(l, s.task), s.input + s.output),
            if (withHost) s.host,
          ]),
          hint: _outcome(l, s.outcome),
          hintColor: s.outcome == 'ok' ? null : p.err,
        ),
      ),
  ];
}

/// "Full log": a page of its own, with the back arrow to the privacy page,
/// adding where each send went.
Future<void> openFullLog(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const _FullLog()));

class _FullLog extends ConsumerWidget {
  const _FullLog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    return MTSettingsPage(
      title: l.aiProviderSentLog,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.aiSentLead,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: p.ink2),
          ),
          ProviderCard(children: sentRows(context, ref, withHost: true)),
          const SizedBox(height: MTSpace.sm),
          Text(
            l.aiSentFoot,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
  }
}

/// The private folders and tags in a sheet, chosen together; the count of
/// clips set aside follows every tick, and "Save" keeps the choice.
Future<void> pickPrivate(BuildContext context) => showMTSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => const _Picker(),
);

class _Picker extends ConsumerStatefulWidget {
  const _Picker();

  @override
  ConsumerState<_Picker> createState() => _PickerState();
}

class _PickerState extends ConsumerState<_Picker> {
  late final PrivateList _start =
      ref.read(aiPrivateProvider).valueOrNull ?? PrivateList.empty;
  late Set<String> _folders = {..._start.folders};
  late Set<String> _tags = {..._start.tags};

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
    final folders = _counts(items.map((i) => i.topFolder).nonNulls);
    final tags = _counts(items.expand((i) => i.tags));
    final picked = PrivateList(folders: _folders, tags: _tags);

    List<Widget> group(
      String title,
      MTIconData icon,
      List<(String, int)> names,
      Set<String> chosen,
      void Function(Set<String>) set,
    ) => [
      if (names.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            MTSpace.md,
            MTSpace.md,
            MTSpace.md,
            0,
          ),
          child: Text(title, style: text.labelSmall?.copyWith(color: p.ink3)),
        ),
      for (final (name, count) in names)
        CheckboxListTile(
          value: chosen.contains(name),
          secondary: MTIcon(icon, size: 18, color: p.ink3),
          title: Text(name),
          subtitle: Text('$count'),
          onChanged: (on) => setState(
            () => set(
              on == true ? {...chosen, name} : ({...chosen}..remove(name)),
            ),
          ),
        ),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: mtSheetBottomPad(context)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(MTSpace.md),
            child: Text(l.aiPrivateTitle, style: text.titleMedium),
          ),
          Flexible(
            child: folders.isEmpty && tags.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(MTSpace.md),
                    child: Text(l.aiPrivateEmptyLibrary),
                  )
                : ListView(
                    shrinkWrap: true,
                    children: [
                      ...group(
                        l.aiPrivateFolders,
                        MTIcons.folder,
                        folders,
                        _folders,
                        (f) => _folders = f,
                      ),
                      ...group(
                        l.aiPrivateTags,
                        MTIcons.tags,
                        tags,
                        _tags,
                        (t) => _tags = t,
                      ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(MTSpace.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.aiPrivatePickSum(privateCount(items, picked)),
                    style: text.bodySmall?.copyWith(color: p.ink2),
                  ),
                ),
                const SizedBox(width: MTSpace.sm),
                FilledButton(
                  onPressed: () async {
                    await ref.read(aiPrivateProvider.notifier).set(picked);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(l.aiSave),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Each name with how many clips carry it, the largest first.
List<(String, int)> _counts(Iterable<String> names) {
  final counts = <String, int>{};
  for (final n in names) {
    counts[n] = (counts[n] ?? 0) + 1;
  }
  return [for (final e in counts.entries) (e.key, e.value)]
    ..sort((a, b) => b.$2.compareTo(a.$2));
}

/// "Erase everything AI made?", with the numbers before the yes; then it
/// goes, here and on the other devices.
Future<void> eraseWithConfirm(BuildContext context, WidgetRef ref) async {
  final l = context.mtl;
  final count = await ref.read(aiMadeProvider.future);
  if (!context.mounted) return;
  final yes = await showMTDialog<bool>(
    context: context,
    builder: (context) {
      final p = MTThemeX.of(context).palette;
      final text = Theme.of(context).textTheme;
      return AlertDialog(
        title: Text(l.aiEraseTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.aiEraseWhat, style: text.labelMedium),
              for (final line in madeLines(l, count))
                Text('• $line', style: text.bodyMedium),
              const SizedBox(height: MTSpace.md),
              Text(l.aiEraseEverywhere, style: text.bodySmall),
              const SizedBox(height: MTSpace.xs),
              Text(
                l.aiEraseStays,
                style: text.bodySmall?.copyWith(color: p.ink2),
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
            style: FilledButton.styleFrom(backgroundColor: p.err),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.aiEraseGo),
          ),
        ],
      );
    },
  );
  if (yes != true) return;
  await ref.read(aiEraserProvider).eraseAll();
  if (context.mounted) showMTSnack(context, l.aiErased);
}
