import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show LogLevel;
import 'package:mt_ui/mt_ui.dart' show MTSecretClipboard;

import '../../di.dart';
import '../setup_data.dart';

/// The provider's settings and key, in Ember's own preferences and
/// Windows' secret store.
final aiProviderStoreProvider = Provider<AiProviderStore>(
  (ref) => AiProviderStore(
    store: ref.watch(keyValueStoreProvider),
    secrets: ref.watch(secretStoreProvider),
    mutex: ref.watch(prefsMutexProvider),
    prefix: 'ember_',
    ledger: ref.watch(aiLedgerProvider),
  ),
);

/// What was spent, in `%APPDATA%\MeTube Ember\ai\ledger.json`; overridden
/// in main. Null (tests) keeps no count.
final aiLedgerProvider = Provider<AiLedger?>((ref) => null);

/// How requests leave; tests hand in replies here.
final aiTransportProvider = Provider<AiTransport Function(AiEndpoint)?>(
  (ref) => null,
);

/// The provider page as it stands.
final class AiProviderState {
  const AiProviderState({
    this.settings,
    this.keySaved = false,
    this.budget = const AiBudget(),
    this.prices = const {},
  });

  final AiProviderSettings? settings;
  final bool keySaved;
  final AiBudget budget;
  final Map<String, AiPrice> prices;

  bool get missingKey =>
      settings != null && settings!.template.needsKey && !keySaved;
}

final aiProviderStateProvider =
    AsyncNotifierProvider<AiProviderController, AiProviderState>(
      AiProviderController.new,
    );

/// Every change the provider page makes, each saved at once.
class AiProviderController extends AsyncNotifier<AiProviderState> {
  AiProviderStore get _store => ref.read(aiProviderStoreProvider);

  @override
  Future<AiProviderState> build() => _read();

  Future<AiProviderState> _read() async {
    final s = await _store.read();
    return AiProviderState(
      settings: s,
      keySaved: s != null && await _store.readKey(s) != null,
      budget: await _store.budget(),
      prices: await _store.prices(),
    );
  }

  Future<void> _change(Future<void> Function() write) async {
    await write();
    state = AsyncData(await _read());
  }

  /// The provider ready for a request, with [key] in place of the saved
  /// one when the wizard tests a key not yet saved.
  Future<AiProvider?> provider({
    AiProviderSettings? settings,
    AiSecret? key,
  }) async {
    final s = settings ?? state.valueOrNull?.settings;
    if (s == null) return null;
    final saved = key == null ? await _store.readKey(s) : null;
    final endpoint = s.endpoint;
    return AiProvider(
      endpoint,
      key: key != null && !key.isEmpty ? AiKey(endpoint.host, key) : saved,
      transport: ref.read(aiTransportProvider)?.call(endpoint),
      rules: _store.rules,
      log: (line, {required failed}) => unawaited(
        ref
            .read(loggerProvider)
            .log(
              line,
              level: failed ? LogLevel.warn : LogLevel.info,
              tag: 'ai',
            ),
      ),
    );
  }

  Future<void> add(AiProviderSettings settings, {AiSecret? key}) =>
      _change(() async {
        await _store.save(settings, key: key);
        _forgetCopied(key);
      });

  /// A key just saved is taken off the clipboard, where it was copied
  /// from the provider's page and would otherwise wait for the next paste.
  /// Not waited for: the key is saved whether or not the clipboard answers.
  void _forgetCopied(AiSecret? key) {
    if (key == null || key.isEmpty) return;
    unawaited(MTSecretClipboard.clearIfHolds(key.reveal()));
  }

  Future<void> change(AiProviderSettings Function(AiProviderSettings) f) =>
      _change(() async {
        final s = await _store.read();
        if (s != null) await _store.save(f(s));
      });

  Future<void> replaceKey(AiSecret key) => _change(() async {
    final s = await _store.read();
    if (s == null) return;
    await _store.save(s, key: key);
    _forgetCopied(key);
  });

  Future<void> deleteKey() => _change(_store.deleteKey);

  /// Forgets the provider and its key, to set up another.
  Future<void> remove() => _change(_store.remove);

  Future<void> setBudget(int? tokens) =>
      _change(() => _store.setBudget(tokens));

  Future<void> setPrices(Map<String, AiPrice> prices) =>
      _change(() => _store.setPrices(prices));

  /// Tests the saved provider and keeps what it found, so the page can say
  /// when it last passed.
  Future<AiConnectionReport?> test() async {
    final s = state.valueOrNull?.settings;
    final p = await provider();
    if (s == null || p == null) return null;
    final report = await testConnection(p, model: s.modelFor(AiTask.summary));
    await change(
      (now) => now.copyWith(
        check: AiCheck(
          at: DateTime.now(),
          passed: report.passed,
          models: report.models.length,
          structured: report.passed,
          failure: report.failure?.kind.name,
        ),
      ),
    );
    return report;
  }
}

/// This month's use, from the ledger.
final aiUsageProvider = FutureProvider<AiMonth?>((ref) async {
  ref.watch(aiProviderStateProvider);
  return ref.watch(aiLedgerProvider)?.month();
});

/// The newest sends first.
final aiSentProvider = FutureProvider<List<AiSent>>(
  (ref) async => await ref.watch(aiLedgerProvider)?.sent() ?? const [],
);

/// The models the saved provider offers, asked when a picker opens.
final aiModelsProvider = FutureProvider.autoDispose<List<AiModel>>((ref) async {
  final p = await ref.read(aiProviderStateProvider.notifier).provider();
  return p == null ? const [] : p.models();
});
