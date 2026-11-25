import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../library/library_providers.dart';
import '../transcripts/transcript_openers.dart';
import 'ai_ends.dart';

/// Opens what a tapped AI notification named, over the library it lights:
/// the clip's summary, or its text, where a translation shows in its own
/// language as it does once whole.
void openAiResult(BuildContext context, WidgetRef ref, AiOpen open) {
  ref.read(aiOpenProvider.notifier).state = null;
  // After the frame: the tap may have just brought the library back.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    final items = ref.read(libraryItemsProvider).valueOrNull ?? const [];
    for (final item in items) {
      if (item.canonicalUrl != open.canonicalUrl) continue;
      showTranscriptSheet(context, item, '', summaryFirst: open.summary);
      return;
    }
  });
}
