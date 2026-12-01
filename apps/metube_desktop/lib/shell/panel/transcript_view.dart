import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/transcripts_data.dart';
import '../../features/clip/text_source_menu.dart';
import '../../features/clip/transcript_actions.dart';
import '../../features/reading/reading_room.dart';
import '../../data/screen/screen_data.dart';
import '../../features/screen/screen_action.dart';
import '../../features/screen/screen_findings_block.dart';
import '../../features/screen/screen_switch.dart';
import '../../features/speech/speech_empty.dart';
import 'transcript_lines_view.dart';

export 'transcript_lines_view.dart' show TranscriptLines, TranscriptLinesState;

/// Where Ctrl+F goes while the side panel shows a transcript: its find bar.
final panelFindProvider = Provider<ValueNotifier<VoidCallback?>>((ref) {
  final hook = ValueNotifier<VoidCallback?>(null);
  ref.onDispose(hook.dispose);
  return hook;
});

/// What Ctrl+F finds in: the reading room's text, else the side panel's
/// transcript; null leaves it to the window's search.
VoidCallback? findHere(WidgetRef ref) =>
    ref.read(readingFindProvider).value ?? ref.read(panelFindProvider).value;

/// The playing clip's transcript, lighting the line being said and keeping
/// it in view; a click on a line plays from there.
class TranscriptView extends ConsumerWidget {
  const TranscriptView({super.key, required this.item, required this.player});

  final PlaylistItem item;
  final MTPlayer player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = item.canonicalUrl;
    final transcript = ref.watch(
      transcriptForProvider((
        canonicalUrl: url,
        serverFilename: item.serverFilename,
      )),
    );
    final screen = ref.watch(screenTextForProvider(url)).valueOrNull;
    final shown = screen == null || screen.isEmpty ? null : screen;
    // Asked for from the source menu: the screen's tab shows how its
    // reading goes, and what it found, beside what was said.
    final screenJob = ref.watch(screenReaderProvider)[url];
    final screenState = Center(
      child: SingleChildScrollView(child: ScreenAction(canonicalUrl: url)),
    );
    Widget lines(Transcript t) => TranscriptLines(
      key: ValueKey(url),
      segments: t.segments,
      player: player,
      findHook: ref.read(panelFindProvider),
      source: speechSourceLine(context, t),
      sourceAction: TranscriptAction(transcript: t),
      header: TextSourceButton(shown: t),
    );
    Widget screenLines(ScreenText s) => TranscriptLines(
      key: ValueKey('$url screen'),
      segments: screenSegments(s),
      player: player,
      findHook: ref.read(panelFindProvider),
      source: screenSourceLine(context, s),
      lead: ScreenFindingsBlock(screen: s),
      sourceAction: Wrap(
        spacing: MTSpace.md,
        children: [
          ScreenReadAgainLink(canonicalUrl: url),
          ScreenDeleteLink(canonicalUrl: url),
        ],
      ),
    );
    Widget speechEmpty({bool screenOffer = true}) => Center(
      child: SingleChildScrollView(
        child: SpeechEmpty(
          canonicalUrl: url,
          duration: item.duration,
          screenOffer: screenOffer,
        ),
      ),
    );
    return switch (transcript) {
      AsyncData(value: final t?) when !t.isEmpty =>
        shown != null
            ? SaidOrShown(said: lines(t), shown: screenLines(shown))
            : screenJob != null || screen != null
            ? SaidOrShown(
                shownFirst: screenJob != null,
                said: lines(t),
                shown: screenState,
              )
            : lines(t),
      AsyncLoading() => const Center(child: MTSpinner()),
      // Only the screen so far: it shows first, and what was said keeps
      // its way to being written down beside it.
      _ when shown != null => SaidOrShown(
        shownFirst: true,
        said: speechEmpty(screenOffer: false),
        shown: screenLines(shown),
      ),
      _ => speechEmpty(),
    };
  }
}
