import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../screen/screen_data.dart';

final summaryScreenOnProvider = AsyncNotifierProvider<SummaryScreenOn, bool>(
  SummaryScreenOn.new,
);

/// "What is written on screen" in the summary's settings: on by default,
/// so a clip whose screen was read is summarised from it and from what was
/// said together. Only this computer reads screens, so the phone has no
/// such setting.
class SummaryScreenOn extends AsyncNotifier<bool> {
  static const key = 'ai_summary_screen';

  @override
  Future<bool> build() async =>
      await ref.read(keyValueStoreProvider).getBool(key) ?? true;

  Future<void> set(bool on) async {
    state = AsyncData(on);
    final store = ref.read(keyValueStoreProvider);
    await ref.read(prefsMutexProvider).run(() => store.setBool(key, on));
  }
}

/// The screen text a clip's summary is made with: its reading when there is
/// one with anything in it and the setting is on; otherwise null.
final summaryScreenForProvider = FutureProvider.family<ScreenText?, String>((
  ref,
  canonicalUrl,
) async {
  if (!await ref.watch(summaryScreenOnProvider.future)) return null;
  final screen = await ref.watch(screenTextForProvider(canonicalUrl).future);
  return screen == null || screen.isEmpty ? null : screen;
});
