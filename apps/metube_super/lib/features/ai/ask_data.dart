import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show PrivateList;

import '../../di.dart';
import '../library/library_providers.dart';
import '../screen/screen_data.dart' show screenStoreProvider;
import '../transcripts/transcripts_state.dart';
import 'card_data.dart';
import 'privacy_data.dart';
import 'provider_data.dart';

/// The user's choices for questions on this phone.
final askSettingsProvider =
    AsyncNotifierProvider<AskSettingsState, AskSettings>(AskSettingsState.new);

class AskSettingsState extends AsyncNotifier<AskSettings> {
  AskSettingsStore get _store =>
      AskSettingsStore(ref.read(keyValueStoreProvider), prefix: 'ai_');

  @override
  Future<AskSettings> build() => _store.read();

  Future<void> change(AskSettings Function(AskSettings s) edit) async {
    final next = edit(state.valueOrNull ?? const AskSettings());
    await _store.write(next);
    state = AsyncData(next);
  }
}

/// The model questions are asked of, or null when there is none to ask:
/// no provider, no model, or all AI stopped.
final askModelProvider = Provider<String?>((ref) {
  if (ref.watch(aiOffProvider)) return null;
  final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  return settings?.modelFor(AiTask.questions);
});

/// The "Ask" tab and "Ask your library" show: turned on, and a model to
/// ask.
final askOfferedProvider = Provider<bool>(
  (ref) =>
      (ref.watch(askSettingsProvider).valueOrNull?.on ?? false) &&
      ref.watch(askModelProvider) != null,
);

/// Whether [clip] is kept from the provider set up now: private, and the
/// provider not on the home network by its address. Its question box says
/// so in place of the field, rather than failing once asked. Only a first
/// answer, as the name can resolve anywhere: the provider checks the
/// address it connects to all the same.
final askClipKeptProvider = Provider.family<bool, String>((ref, clip) {
  final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  if (settings == null || looksLikeHomeName(settings.endpoint.host)) {
    return false;
  }
  final private = ref.watch(aiPrivateProvider).valueOrNull;
  final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
  final item = items.where((i) => i.canonicalUrl == clip).firstOrNull;
  return item != null &&
      (private?.covers(folder: item.topFolder, tags: item.tags) ?? false);
});

/// Makes the engine for a question; replaced in tests by one that answers
/// from a script.
final askEngineMakerProvider =
    Provider<Future<AskEngine?> Function({String? clip})>(
      (ref) =>
          ({String? clip}) => askEngineFor(ref, clip: clip),
    );

/// The engine for the provider as it is set up now, over [clip] alone or
/// the whole library; null without a provider or a model. The phone reads
/// no text off the screen, so the transcripts are all there is to search.
Future<AskEngine?> askEngineFor(Ref ref, {String? clip}) async {
  final model = ref.read(askModelProvider);
  if (model == null) return null;
  final provider = await ref.read(aiProviderStateProvider.notifier).provider();
  if (provider == null) return null;
  final items = await ref.read(libraryItemsProvider.future);
  final source = LibraryAskSource(
    index: await ref.read(transcriptIndexProvider.future),
    items: {
      for (final i in items)
        i.canonicalUrl: AskClip(
          title: i.title,
          folder: i.topFolder,
          tags: i.tags,
        ),
    },
    // What this phone read on a clip's screen, as the computer does.
    screenOf: (url) async => await ref.read(screenStoreProvider)?.read(url),
    private: ref.read(aiPrivateProvider).valueOrNull ?? PrivateList.empty,
    onlyClip: clip,
  );
  final settings = ref.read(askSettingsProvider).valueOrNull;
  return AskEngine(
    provider: provider,
    model: model,
    source: source,
    limits: settings?.limits ?? const AskLimits(),
    ledger: ref.read(aiLedgerProvider),
    language: languageName(ref.read(cardLanguageProvider)),
    languages: source.languages(),
  );
}

/// How many clips the library leaves out of a question for being private,
/// for the lines before and after a question to the library.
final askPrivateCountProvider = FutureProvider<int>((ref) async {
  final private = await ref.watch(aiPrivateProvider.future);
  final items = await ref.watch(libraryItemsProvider.future);
  return items
      .where((i) => private.covers(folder: i.topFolder, tags: i.tags))
      .length;
});
