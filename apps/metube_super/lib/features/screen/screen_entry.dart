import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import '../transcripts/clip_text_frame.dart';
import '../transcripts/transcript_moment.dart';
import 'screen_data.dart';
import 'screen_send.dart' show screenSendReady;
import 'screen_send_flow.dart';
import 'screen_view.dart';

/// Reads a provider, from a widget's ref or the app's container alike.
typedef ScreenReadFn = T Function<T>(ProviderListenable<T> provider);

/// Starts reading [url]'s screen, found in the library by its address.
Future<void> readScreenWith(ScreenReadFn read, String url) async {
  final items = await read(libraryItemsProvider.future);
  final item = items.where((i) => i.canonicalUrl == url).firstOrNull;
  if (item == null) return;
  await read(screenJobsProvider.notifier).read(item);
}

Future<void> readScreenOf(WidgetRef ref, String url) =>
    readScreenWith(ref.read, url);

/// Whether [url]'s screen was read here, or is being read: what decides
/// the "On screen" tab and the menu's wording.
bool screenShown(WidgetRef ref, String url) =>
    ref.watch(screenJobsProvider).containsKey(url) ||
    ref.watch(screenTextForProvider(url)).valueOrNull != null;

/// Whether reading [url]'s screen is offered: on this phone or by Gemini,
/// either allowed, and never read.
bool screenOffered(WidgetRef ref, String url) =>
    ((ref.watch(screenOnProvider).valueOrNull ?? false) ||
        screenSendReady(ref)) &&
    !screenShown(ref, url);

/// The clip menu's row: "Read what is written on screen" the first time,
/// then "On screen", which opens what was found. For any clip, with a
/// transcript or not: reels that show a link often have none. Nothing
/// while reading is off and the clip was never read.
class ScreenMenuTile extends ConsumerWidget {
  const ScreenMenuTile({super.key, required this.item, required this.host});

  final LibraryItem item;

  /// The screen under the menu, which outlives it and opens the sheet.
  final BuildContext host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = item.canonicalUrl;
    final shown = screenShown(ref, url);
    if (!shown && !screenOffered(ref, url)) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final style = Theme.of(context).textTheme.bodyMedium;
    return ListTile(
      leading: MTIcon(MTIcons.screenText, color: shown ? p.ink2 : p.accentInk),
      title: Text(
        shown ? l.screenFound : l.desktopScreenGo,
        style: shown
            ? style
            : style?.copyWith(color: p.accentInk, fontWeight: FontWeight.w700),
      ),
      onTap: () async {
        final app = ProviderScope.containerOf(context, listen: false);
        Navigator.pop(context);
        void open() {
          if (host.mounted) showScreenSheet(host, item);
        }

        // Read here, the sheet opens at once; sent to Gemini, once the
        // pictures are sent; neither when the choice was put away.
        if (shown || await startScreen(host, app, item, onSent: open)) open();
      },
    );
  }
}

/// The source sheet's row: reads the screen of the clip shown, whose tab
/// then appears beside the transcript with how far it has got.
class ScreenSourceRow extends ConsumerWidget {
  const ScreenSourceRow({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!screenOffered(ref, url)) return const SizedBox.shrink();
    final p = MTThemeX.of(context).palette;
    return ListTile(
      leading: MTIcon(MTIcons.screenText, color: p.accentInk),
      title: Text(
        context.mtl.desktopScreenGo,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: p.accentInk, fontWeight: FontWeight.w700),
      ),
      onTap: () {
        // The app's root outlives this sheet and opens what comes next.
        final host = Navigator.of(context, rootNavigator: true).context;
        Navigator.pop(context);
        unawaited(startScreenFor(host, url));
      },
    );
  }
}

/// What [item]'s screen holds, in a sheet of its own: for a clip with no
/// transcript, whose text sheet does not open. A tap on a line closes it
/// and plays from there.
void showScreenSheet(BuildContext host, LibraryItem item) {
  final app = ProviderScope.containerOf(host, listen: false);
  unawaited(
    showMTSheet<void>(
      context: host,
      isScrollControlled: true,
      // Over the whole app, as every sheet is: on the library's own
      // navigator, its "Add a link" button floated over the lines.
      useRootNavigator: true,
      builder: (sheet) => clipTextFrame(
        inSheet: true,
        body: (scroll) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(sheet).textTheme.titleMedium,
            ),
            const SizedBox(height: MTSpace.sm),
            Expanded(
              child: ScreenView(
                url: item.canonicalUrl,
                scroll: scroll,
                onMoment: (start) {
                  Navigator.pop(sheet);
                  unawaited(playFromMoment(host, app.read, item, start));
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
