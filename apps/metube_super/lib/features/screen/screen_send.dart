import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import '../ai/hear_data.dart' show hearKeyProvider;
import '../ai/provider_data.dart';

/// "Send the clip's frames to the provider to read": off until turned
/// on, and offered only with a Gemini key, the one "Hear and translate"
/// uses. Each clip is still asked about before anything is sent.
final screenSendOnProvider = AsyncNotifierProvider<ScreenSendOn, bool>(
  ScreenSendOn.new,
);

class ScreenSendOn extends AsyncNotifier<bool> {
  static const key = 'ai_screen_send';

  @override
  Future<bool> build() async =>
      await ref.read(keyValueStoreProvider).getBool(key) ?? false;

  Future<void> set(bool on) async {
    await ref.read(keyValueStoreProvider).setBool(key, on);
    state = AsyncData(on);
  }
}

/// Whether sending frames can be offered now: turned on, and a Gemini key
/// saved to send them with.
bool screenSendReady(WidgetRef ref) =>
    (ref.watch(screenSendOnProvider).valueOrNull ?? false) &&
    ref.watch(hearKeyProvider).valueOrNull != null;

/// Makes the client that sends a clip's frames to Gemini, with the
/// hearing key and the user's privacy settings as they are when it is
/// made; null without a key. Overridden in tests.
final screenSeeingMakerProvider = Provider<Future<ScreenSeeing?> Function()>(
  (ref) => () async {
    final hear = await ref.read(hearKeyProvider.future);
    if (hear == null) return null;
    return ScreenSeeing(
      key: hear.key,
      model: hear.model,
      transport:
          ref.read(aiTransportProvider)?.call(Hearing.endpoint) ??
          AiHttp(Hearing.endpoint),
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
  },
);
