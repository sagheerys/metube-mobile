import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ai/provider_data.dart';
import '../../transcripts/transcripts_state.dart';
import 'settings_index.dart';

/// What the settings index needs to know to say which settings do not
/// show yet, read from the provider and the switch that decide it.
final superSettingsStateProvider = Provider<SuperSettingsState>((ref) {
  final provider = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  return (
    provider: provider != null,
    local: provider?.local ?? false,
    transcripts: ref.watch(transcriptsEnabledProvider).valueOrNull ?? false,
  );
});

/// **The page inside a pane a search asked for**, on a tablet held
/// sideways, where a pane's pages (a feature of the provider's, managing
/// transcripts) open in the pane's own place rather than at an address.
/// Kept until the pane that holds the page is built and takes it.
abstract final class SettingsSubPage {
  static final ValueNotifier<String?> wanted = ValueNotifier(null);

  static void request(String page) {
    wanted.value = null;
    wanted.value = page;
  }

  /// Whether [page] was asked for, taking the ask if it was.
  static bool take(String page) {
    if (wanted.value != page) return false;
    wanted.value = null;
    return true;
  }
}
