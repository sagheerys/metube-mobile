import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:path_provider/path_provider.dart';

import '../../di.dart';
import '../transcripts/transcripts_state.dart';
import 'audio_cut.dart';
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
ClipHearing hearingWith(Ref ref, AiKey key, String model, {Duration? length}) =>
    ClipHearing(
      key: key,
      model: model,
      transport:
          ref.read(aiTransportProvider)?.call(Hearing.endpointFor(length)) ??
          AiHttp(Hearing.endpointFor(length)),
      rules: ref.read(aiProviderStoreProvider).rules,
      ledger: ref.read(aiLedgerProvider),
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

/// Where a clip waits between the server and the provider; emptied after.
final hearFolderProvider = FutureProvider<Directory>(
  (ref) async => Directory('${(await getTemporaryDirectory()).path}/hear'),
);

/// The longest clip heard on a phone. Its compressed sound would fit the
/// request limit for about an hour, but the answer is the bound: every
/// line comes back in one reply, and 33 minutes of dense speech took 48k
/// of the model's output tokens (measured 2026-11-24). Past this, a reply
/// could be cut short.
const hearMaxMinutes = 40;

/// What the provider receives for [length]: the sound copied as it is
/// (about 128 kbps), or compressed when that would pass the limit. An
/// estimate for the sheet, before anything is pulled.
int? hearSoundEstimate(Duration? length) {
  if (length == null) return null;
  final copied = length.inSeconds * 16000;
  return copied <= Hearing.maxBytes
      ? copied
      : length.inSeconds * ChannelAudioCutter.bitRate ~/ 8;
}

/// The clip's sound as bytes, for the provider: cut from its copy on this
/// phone, else from the file pulled from the server into
/// [hearFolderProvider], which is deleted once read. Where the phone
/// cannot cut, the whole file goes as it is, under [Hearing.maxBytes].
/// [onPulled] is told the share done, pulling then cutting.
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
  final cutter = ref.read(audioCutterProvider);
  if (cutter != null && (item.duration?.inMinutes ?? 0) >= hearMaxMinutes) {
    throw tooLarge;
  }
  final folder = await ref.read(hearFolderProvider.future);
  await folder.create(recursive: true);
  final local = item.localPath;
  final String source;
  final String name;
  var pulled = false;
  if (local != null && await File(local).exists()) {
    source = local;
    name = local;
  } else {
    final server = item.serverFilename;
    final api = ref.read(apiClientProvider);
    if (server == null || api == null) {
      throw AiFailure(AiFailureKind.unreachable, code: 'no_file');
    }
    if (cutter == null && (item.sizeBytes ?? 0) > Hearing.maxBytes) {
      throw tooLarge;
    }
    final ext = server.contains('.') ? server.split('.').last : 'mp4';
    source = await pullForHearing(
      api,
      server,
      '${folder.path}/clip.$ext',
      cancel,
      (share) {
        onPulled?.call(cutter == null ? share : share * _pullPart);
      },
      whole: cutter != null,
    );
    name = server;
    pulled = true;
  }
  try {
    if (cutter != null) {
      final sound = await _cut(cutter, source, folder, (share) {
        onPulled?.call(pulled ? _pullPart + share * (1 - _pullPart) : share);
      });
      if (sound != null) {
        if (sound.bytes.length > Hearing.maxBytes) throw tooLarge;
        return sound;
      }
    }
    final file = File(source);
    if (await file.length() > Hearing.maxBytes) throw tooLarge;
    return (bytes: await file.readAsBytes(), name: name);
  } finally {
    if (pulled) await removeHeardFile(File(source));
  }
}

/// The share of the progress the pull takes when the sound is cut after.
const _pullPart = 0.7;

/// The sound of [source], read and deleted, named as its container (M4A,
/// or OGG for Opus copied as it is); null when the phone could not read
/// it, and the file itself goes instead.
Future<({List<int> bytes, String name})?> _cut(
  AudioCutter cutter,
  String source,
  Directory folder,
  void Function(double share) onProgress,
) async {
  try {
    final cut = await cutter.cut(
      source,
      output: '${folder.path}/sound.m4a',
      maxBytes: Hearing.maxBytes,
      onProgress: onProgress,
    );
    final file = File(cut.path);
    final bytes = await file.readAsBytes();
    await removeHeardFile(file);
    return (bytes: bytes, name: file.uri.pathSegments.last);
  } on AudioCutFailed catch (e) {
    if (e.reason == 'cancelled') throw AiFailure(AiFailureKind.cancelled);
    return null;
  }
}

/// [server]'s file into [path], for hearing here or by the provider.
/// Unless the file is to be pulled [whole]
/// and its sound cut after, it stops once the server says it is past the
/// limit, where its size is known.
Future<String> pullForHearing(
  MeTubeApiClient api,
  String server,
  String path,
  TransferCancel? cancel,
  void Function(double share) onShare, {
  required bool whole,
}) async {
  var over = false;
  try {
    return await Transfer(api: api).pull(
      serverFilename: server,
      savePath: path,
      cancel: cancel,
      onBytes: (received, total) {
        if (total > 0) onShare(received / total);
        if (!whole && total > Hearing.maxBytes && !over) {
          over = true;
          cancel?.cancel();
        }
      },
    );
  } on CancelledException {
    if (over) {
      throw AiFailure(AiFailureKind.inputTooLong, code: 'file_too_large');
    }
    throw AiFailure(AiFailureKind.cancelled);
  } on MTApiException catch (e) {
    throw AiFailure(AiFailureKind.unreachable, code: e.runtimeType.toString());
  }
}

/// Deletes a scratch file of a hearing; a file that stays is no failure.
Future<void> removeHeardFile(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    // A file left in the cache folder is cleared with it; never a failure.
  }
}
