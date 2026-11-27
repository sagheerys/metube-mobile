import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/ai/auto_tags_data.dart';
import '../../../data/ai/provider_data.dart';
import '../../../data/link/link_settings.dart';
import '../../../data/screen/screen_data.dart';
import '../../../data/speech/speech_settings.dart';
import 'settings_index.dart';

/// What the settings index needs to know to say which settings do not
/// show yet, read from the switches and the provider that decide it.
final emberSettingsStateProvider = Provider<EmberSettingsState>((ref) {
  final provider = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  return (
    provider: provider != null,
    local: provider?.local ?? false,
    link: ref.watch(linkSettingsProvider).on,
    speech: ref.watch(speechSettingsProvider).on,
    screen: ref.watch(screenOnProvider),
    tags: ref.watch(autoTagsOnProvider).valueOrNull ?? false,
  );
});
