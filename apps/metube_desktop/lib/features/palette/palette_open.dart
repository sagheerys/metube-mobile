import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_media/library.dart';

import '../../di.dart';
import '../../router.dart';

/// Plays [item] from [start], the moment the words were said, and opens
/// its page when it has a picture.
Future<void> playFromMoment(
  WidgetRef ref,
  GoRouter router,
  LibraryItem item,
  Duration start,
) async {
  final player = ref.read(playerProvider);
  await player.setLooping(false);
  await player.playItems([toPlaylistItem(item)]);
  await player.seek(start);
  if (!item.isAudio) router.go(EmberRoutes.item(item.canonicalUrl));
}

/// A clip found by what its summary holds or names: played from the moment
/// when there is one, its page opened otherwise.
Future<void> openFound(
  WidgetRef ref,
  GoRouter router,
  LibraryItem item,
  Duration? at,
) async {
  if (at == null) {
    router.go(EmberRoutes.item(item.canonicalUrl));
  } else {
    await playFromMoment(ref, router, item, at);
  }
}
