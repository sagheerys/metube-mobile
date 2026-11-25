import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import '../../di.dart';
import '../library_data.dart';
import '../transcripts_data.dart';
import 'batch_jobs.dart';
import 'batch_plan.dart';
import 'card_data.dart';
import 'provider_data.dart';

/// A folder's "summarise every new clip": since when, the model, and the
/// most it may spend in a month before it stops on its own.
typedef FolderRule = ({DateTime since, String model, int cap});

/// What a rule spent this month, in tokens, counted as each clip is
/// queued from the estimate before sending: the estimate errs high.
typedef FolderRuleSpent = ({String month, int tokens});

/// A rule's cap until the user changes it.
const folderRuleDefaultCap = 200000;

final folderRulesProvider =
    AsyncNotifierProvider<FolderRules, Map<String, FolderRule>>(
      FolderRules.new,
    );

/// The folders that summarise each new clip by themselves, off until the
/// user turns one on, each with its own cap and under the day's cap on
/// automatic work. Kept on this computer: the phone does not summarise
/// in the background.
class FolderRules extends AsyncNotifier<Map<String, FolderRule>> {
  static const key = 'ember_ai_folder_rules';
  static const spentKey = 'ember_ai_folder_rule_spent';

  @override
  Future<Map<String, FolderRule>> build() async {
    final raw = await ref.read(keyValueStoreProvider).getString(key);
    final rules = <String, FolderRule>{};
    if (raw == null) return rules;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return rules;
      for (final e in json.entries) {
        final v = e.value;
        if (v is! Map) continue;
        final since = DateTime.tryParse('${v['since']}');
        final model = v['model'];
        final cap = v['cap'];
        if (since == null || model is! String || cap is! int) continue;
        rules['${e.key}'] = (since: since, model: model, cap: cap);
      }
    } on FormatException {
      return rules;
    }
    return rules;
  }

  Future<void> _save(Map<String, FolderRule> rules) async {
    final kv = ref.read(keyValueStoreProvider);
    await ref
        .read(prefsMutexProvider)
        .run(
          () => kv.setString(
            key,
            jsonEncode({
              for (final e in rules.entries)
                e.key: {
                  'since': e.value.since.toUtc().toIso8601String(),
                  'model': e.value.model,
                  'cap': e.value.cap,
                },
            }),
          ),
        );
    state = AsyncData(rules);
  }

  /// From now on: the clips already in the folder are a batch's work, not
  /// the rule's.
  Future<void> turnOn(
    String folder, {
    required String model,
    required int cap,
  }) async {
    final rules = {...?state.valueOrNull};
    rules[folder] = (since: DateTime.now(), model: model, cap: cap);
    await _save(rules);
  }

  Future<void> turnOff(String folder) async {
    await _save({...?state.valueOrNull}..remove(folder));
  }

  /// What [folder]'s rule spent this month.
  Future<int> spent(String folder) async {
    final all = await _spentAll();
    final s = all[folder];
    return s != null && s.month == AiLedger.monthOf(DateTime.now())
        ? s.tokens
        : 0;
  }

  Future<void> addSpent(String folder, int tokens) async {
    final kv = ref.read(keyValueStoreProvider);
    final month = AiLedger.monthOf(DateTime.now());
    await ref.read(prefsMutexProvider).run(() async {
      final all = await _spentAll();
      final was = all[folder];
      final now = (was != null && was.month == month ? was.tokens : 0) + tokens;
      all[folder] = (month: month, tokens: now);
      await kv.setString(
        spentKey,
        jsonEncode({
          for (final e in all.entries)
            e.key: {'m': e.value.month, 't': e.value.tokens},
        }),
      );
    });
  }

  Future<Map<String, FolderRuleSpent>> _spentAll() async {
    final raw = await ref.read(keyValueStoreProvider).getString(spentKey);
    final out = <String, FolderRuleSpent>{};
    if (raw == null) return out;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return out;
      for (final e in json.entries) {
        if (e.value case {'m': final String m, 't': final int t}) {
          out['${e.key}'] = (month: m, tokens: t);
        }
      }
    } on FormatException {
      return out;
    }
    return out;
  }
}

/// Watched with the AI's background work: whenever the library changes or
/// a clip's text arrives, each new clip of a folder with a rule that has
/// a text and no summary yet is queued, as automatic work under the day's
/// cap, until the rule's own cap for the month is spent.
final folderRuleWorkProvider = Provider<void>((ref) {
  final queued = <String>{};
  var checking = false;
  Future<void> check() async {
    if (checking) return;
    checking = true;
    try {
      await queueFolderRuleClips(ref, queued);
    } finally {
      checking = false;
    }
  }

  void later() => unawaited(check());
  ref
    ..listen(libraryItemsProvider, (_, _) => later())
    ..listen(transcriptArrivalsProvider, (_, _) => later())
    ..listen(folderRulesProvider, (_, _) => later(), fireImmediately: true);
});

/// One look at every rule's folder. [queued] keeps what was queued this
/// session, so a clip waiting in the queue is not counted twice.
Future<void> queueFolderRuleClips(Ref ref, Set<String> queued) async {
  final rules = await ref.read(folderRulesProvider.future);
  final queue = ref.read(aiQueueProvider);
  if (rules.isEmpty || queue == null) return;
  final items = await ref.read(libraryItemsProvider.future);
  final cards = await ref.read(cardUrlsProvider.future);
  final settings = ref.read(aiProviderStateProvider).valueOrNull?.settings;
  if (settings == null) return;
  final notifier = ref.read(folderRulesProvider.notifier);
  var added = false;
  for (final MapEntry(key: folder, value: rule) in rules.entries) {
    final fresh = <LibraryItem>[
      for (final i in items)
        if (i.isIn(folder) &&
            i.timestamp != null &&
            !i.timestamp!.isBefore(rule.since) &&
            !cards.contains(i.canonicalUrl) &&
            !queued.contains(i.canonicalUrl))
          i,
    ];
    if (fresh.isEmpty) continue;
    final plan = await planBatch(
      ref,
      BatchTask.summary,
      fresh,
      where: (scope: 'folder:$folder', label: folder.split('/').last),
    );
    if (plan == null || plan.urls.isEmpty) continue;
    final each = (plan.tokens / plan.urls.length).ceil();
    var spent = await notifier.spent(folder);
    for (final url in plan.urls) {
      if (spent + each > rule.cap) break;
      await queue.add(
        task: BatchTask.summary.job,
        canonicalUrl: url,
        language: plan.language,
        host: settings.endpoint.host,
        model: rule.model,
        automatic: true,
      );
      queued.add(url);
      spent += each;
      await notifier.addSpent(folder, each);
      added = true;
    }
  }
  if (added) await ref.read(batchJobsProvider.notifier).wake();
}
