import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:path_provider/path_provider.dart';

import '../../di.dart';
import '../transcripts/transcripts_state.dart';
import 'privacy_data.dart';
import 'provider_data.dart';

/// **"Hear and translate"**: the "Translate" button on every clip with no
/// text. On unless turned off; nothing is sent before the user's tap.
final hearOnProvider = AsyncNotifierProvider<HearOn, bool>(HearOn.new);

class HearOn extends AsyncNotifier<bool> {
  static const key = 'super_hear_on';

  @override
  Future<bool> build() async =>
      await ref.read(keyValueStoreProvider).getBool(key) ?? true;

  Future<void> set(bool on) async {
    await ref
        .read(prefsMutexProvider)
        .run(() => ref.read(keyValueStoreProvider).setBool(key, on));
    state = AsyncData(on);
  }
}

/// The key that hears, and the model it reaches.
final class HearKey {
  const HearKey(this.key, this.model, {this.shared = false});

  final AiKey key;
  final String model;

  /// Gemini is also the main provider, and its key serves both.
  final bool shared;
}

final hearKeyProvider = AsyncNotifierProvider<HearKeyController, HearKey?>(
  HearKeyController.new,
);

/// The hearing key in the phone's encrypted store, bound to Gemini's host
/// like every provider key. With none saved, the main provider's key
/// serves when that provider is Gemini, so it is never asked for twice.
class HearKeyController extends AsyncNotifier<HearKey?> {
  static const modelKey = 'super_hear_model';

  String get _host => Hearing.endpoint.host;

  @override
  Future<HearKey?> build() async {
    final model =
        await ref.read(keyValueStoreProvider).getString(modelKey) ??
        Hearing.model;
    final own = decodeStoredKey(
      await ref.read(secretStoreProvider).read(SecretKeys.aiHearKey),
      _host,
    );
    if (own != null) return HearKey(own, model);
    final main = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
    if (main == null || main.endpoint.host != _host) return null;
    final shared = await ref.read(aiProviderStoreProvider).readKey(main);
    return shared == null ? null : HearKey(shared, model, shared: true);
  }

  /// Tests [secret] by reading the models it reaches, which spends none of
  /// its quota, then keeps it with the model to use. Throws [AiFailure]
  /// when it is refused, and nothing is saved.
  Future<void> save(AiSecret secret) async {
    final key = AiKey(_host, secret);
    final model = await hearingWith(ref, key, Hearing.model).check();
    await ref.read(prefsMutexProvider).run(() async {
      await ref
          .read(secretStoreProvider)
          .write(SecretKeys.aiHearKey, encodeStoredKey(_host, secret));
      await ref.read(keyValueStoreProvider).setString(modelKey, model);
    });
    state = AsyncData(HearKey(key, model));
  }

  Future<void> delete() async {
    await ref.read(secretStoreProvider).delete(SecretKeys.aiHearKey);
    ref.invalidateSelf();
    await future;
  }
}

/// The button shows: turned on, AI not stopped, and transcripts on, since
/// what is heard is kept and shown as a transcript. A missing key does not
/// hide it: the sheet then says how to get one.
final hearOfferedProvider = Provider<bool>(
  (ref) =>
      (ref.watch(hearOnProvider).valueOrNull ?? false) &&
      !ref.watch(aiOffProvider) &&
      (ref.watch(transcriptsEnabledProvider).valueOrNull ?? false),
);

/// A hearing with [key], under the user's privacy settings as they are at
/// the moment of sending.
ClipHearing hearingWith(Ref ref, AiKey key, String model) => ClipHearing(
  key: key,
  model: model,
  transport:
      ref.read(aiTransportProvider)?.call(Hearing.endpoint) ??
      AiHttp(Hearing.endpoint),
  rules: ref.read(aiProviderStoreProvider).rules,
  ledger: ref.read(aiLedgerProvider),
  log: (line, {required failed}) => unawaited(
    ref
        .read(loggerProvider)
        .log(line, level: failed ? LogLevel.warn : LogLevel.info, tag: 'ai'),
  ),
);

/// Where a clip waits between the server and the provider; emptied after.
final hearFolderProvider = FutureProvider<Directory>(
  (ref) async => Directory('${(await getTemporaryDirectory()).path}/hear'),
);

/// The clip's file as bytes: its copy on this phone, else pulled from the
/// server into [hearFolderProvider] and deleted once read. A file past
/// [Hearing.maxBytes] stops before it is pulled whole, where its size is
/// known. [onPulled] is told the share pulled so far.
Future<({List<int> bytes, String name})> hearBytes(
  Ref ref,
  LibraryItem item, {
  void Function(double share)? onPulled,
  TransferCancel? cancel,
}) async {
  final tooLarge = AiFailure(
    AiFailureKind.inputTooLong,
    code: 'file_too_large',
  );
  final local = item.localPath;
  if (local != null && await File(local).exists()) {
    final file = File(local);
    if (await file.length() > Hearing.maxBytes) throw tooLarge;
    return (bytes: await file.readAsBytes(), name: local);
  }
  final server = item.serverFilename;
  final api = ref.read(apiClientProvider);
  if (server == null || api == null) {
    throw AiFailure(AiFailureKind.unreachable, code: 'no_file');
  }
  if ((item.sizeBytes ?? 0) > Hearing.maxBytes) throw tooLarge;
  final folder = await ref.read(hearFolderProvider.future);
  await folder.create(recursive: true);
  final ext = server.contains('.') ? server.split('.').last : 'mp4';
  final path = '${folder.path}/clip.$ext';
  var over = false;
  try {
    final saved = await Transfer(api: api).pull(
      serverFilename: server,
      savePath: path,
      cancel: cancel,
      onBytes: (received, total) {
        if (total > 0) onPulled?.call(received / total);
        if (total > Hearing.maxBytes && !over) {
          over = true;
          cancel?.cancel();
        }
      },
    );
    final file = File(saved);
    final bytes = await file.readAsBytes();
    await file.delete();
    if (bytes.length > Hearing.maxBytes) throw tooLarge;
    return (bytes: bytes, name: server);
  } on CancelledException {
    if (over) throw tooLarge;
    throw AiFailure(AiFailureKind.cancelled);
  } on MTApiException catch (e) {
    throw AiFailure(AiFailureKind.unreachable, code: e.runtimeType.toString());
  }
}
