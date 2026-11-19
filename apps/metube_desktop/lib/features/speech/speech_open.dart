import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_media/library.dart';

import '../../data/library_data.dart';
import '../../di.dart';
import '../../router.dart';

/// Asks the shell to show the side panel's transcript tab. A counter, so
/// asking twice in a row still reaches the shell, which listens for it.
final transcriptTabRequestProvider = StateProvider<int>((ref) => 0);

/// Opens a transcribed clip where its new text is read: its page, the
/// clip playing, the transcript tab in front. A clip already playing goes
/// on from where it is rather than starting over.
Future<void> playWithTranscript(
  WidgetRef ref,
  GoRouter router,
  String canonicalUrl,
) async {
  router.go(EmberRoutes.item(canonicalUrl));
  ref.read(transcriptTabRequestProvider.notifier).state++;
  final player = ref.read(playerProvider);
  if (player.state.current?.canonicalUrl == canonicalUrl) return;
  final items = await ref.read(libraryItemsProvider.future);
  final item = items.where((i) => i.canonicalUrl == canonicalUrl).firstOrNull;
  if (item == null) return;
  await player.playItems([toPlaylistItem(item)]);
}
