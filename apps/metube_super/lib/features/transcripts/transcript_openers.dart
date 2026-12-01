import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:mt_media/library.dart';

import '../ai/ask_pane.dart';
import '../ai/translate_bar.dart';
import '../ai/summary_tab.dart';
import '../reading/reading_parts.dart';
import '../reading/reading_screen.dart';
import 'subtitles.dart';
import 'transcript_moment.dart';
import 'transcript_sheet.dart';
import 'transcripts_state.dart';

/// Opens a clip's whole transcript, with [query] lit wherever it was said,
/// or its summary with [summaryFirst].
///
/// Every line plays the clip from its second. [context] belongs to the
/// screen underneath, which outlives the sheet: a tap closes the sheet
/// first, then plays from there.
void showTranscriptSheet(
  BuildContext context,
  LibraryItem item,
  String query, {
  bool summaryFirst = false,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  final transcripts = transcriptsOf(container, item.canonicalUrl);
  if (transcripts.isEmpty) return;
  _open(context, (sheetContext) {
    void moment(Duration start) {
      Navigator.pop(sheetContext);
      playFromMoment(context, container.read, item, start);
    }

    return TranscriptSheet(
      title: item.title,
      query: query,
      transcripts: transcripts,
      language: container.read(subtitlePrefsProvider).language,
      translate: translatePartsFor(item.canonicalUrl, item.title),
      onMoment: moment,
      summary: summaryTab(summaryClipOfItem(item), moment),
      ask: askTab(item.canonicalUrl, item.title, moment),
      screen: true,
      summaryFirst: summaryFirst,
      onRead: (transcript) => openReading(
        context,
        title: item.title,
        byline: item.uploader,
        transcript: transcript,
        onMoment: (start) =>
            playFromMoment(context, container.read, item, start),
      ),
    );
  });
}

/// Opens the transcript of the item [handler] is playing, following along:
/// the line being said is marked and kept in view, and a tap on any line
/// jumps there without leaving the player. It closes itself when the queue
/// moves on, rather than follow another item's time with the wrong words.
void showPlayingTranscript(
  BuildContext context,
  MTAudioHandler handler,
  PlaylistItem playing, {
  bool summaryFirst = false,
}) => _openFollowing(
  context,
  playing,
  summaryFirst: summaryFirst,
  positions: () => handler.positionStream,
  stillPlaying: () => handler.currentItem?.canonicalUrl == playing.canonicalUrl,
  seek: handler.seek,
  isPlaying: handler.playbackState.map((state) => state.playing),
  playPause: () => audioPlayPause(handler),
);

/// The same, for the video [session] is playing.
void showVideoTranscript(
  BuildContext context,
  MTVideoSession session,
  PlaylistItem playing, {
  bool summaryFirst = false,
}) => _openFollowing(
  context,
  playing,
  summaryFirst: summaryFirst,
  positions: () => videoPositions(session),
  stillPlaying: () => session.current?.canonicalUrl == playing.canonicalUrl,
  seek: session.seek,
  isPlaying: videoPlaying(session),
  playPause: session.playPause,
);

/// The same, for the reel on screen, so the shorts reach the transcript
/// the other players offer.
void showReelTranscript(
  BuildContext context,
  MTReelsHandle reel,
  PlaylistItem playing, {
  bool summaryFirst = false,
}) => _openFollowing(
  context,
  playing,
  summaryFirst: summaryFirst,
  positions: () =>
      Stream.periodic(const Duration(milliseconds: 250), (_) => reel.position),
  stillPlaying: () => reel.current?.canonicalUrl == playing.canonicalUrl,
  seek: reel.seek,
);

/// A video's position, sampled: the session tells its listeners of much
/// more than the time, and a quarter second is finer than any caption.
Stream<Duration> videoPositions(MTVideoSession session) =>
    Stream.periodic(const Duration(milliseconds: 250), (_) => session.position);

/// Whether a video plays, sampled as its position is.
Stream<bool> videoPlaying(MTVideoSession session) => Stream.periodic(
  const Duration(milliseconds: 250),
  (_) => session.isPlaying,
).distinct();

/// Plays or pauses the audio, as the transcript's reading view asks.
void audioPlayPause(MTAudioHandler handler) =>
    handler.playbackState.value.playing ? handler.pause() : handler.play();

void _openFollowing(
  BuildContext context,
  PlaylistItem playing, {
  required Stream<Duration> Function() positions,
  required bool Function() stillPlaying,
  required Future<void> Function(Duration) seek,
  Stream<bool>? isPlaying,
  VoidCallback? playPause,
  bool summaryFirst = false,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  final transcripts = transcriptsOf(container, playing.canonicalUrl);
  if (transcripts.isEmpty) return;
  _open(
    context,
    (_) => TranscriptSheet(
      title: playing.title,
      query: '',
      transcripts: transcripts,
      language: container.read(subtitlePrefsProvider).language,
      translate: translatePartsFor(playing.canonicalUrl, playing.title),
      position: positions(),
      stillPlaying: stillPlaying,
      onMoment: seek,
      summary: summaryTab(summaryClipOf(playing), seek),
      ask: askTab(playing.canonicalUrl, playing.title, seek),
      screen: true,
      summaryFirst: summaryFirst,
      onRead: (shown) => openReading(
        context,
        title: playing.title,
        byline: playing.uploader,
        transcript: shown,
        onMoment: seek,
        playback: ReadingPlayback(
          positions: positions,
          seek: seek,
          stillPlaying: stillPlaying,
          playing: isPlaying,
          playPause: playPause,
        ),
      ),
    ),
  );
}

/// The transcripts kept for [url]; empty while transcripts are off.
List<Transcript> transcriptsOf(ProviderContainer container, String url) =>
    container.read(transcriptIndexProvider).valueOrNull?.shownFor(url) ??
    const [];

void _open(BuildContext context, WidgetBuilder builder) {
  showMTSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    // Keeps the handle out of the camera cutout; the bottom is padded by
    // the sheet itself, since this protects the top only.
    useSafeArea: true,
    builder: builder,
  );
}
