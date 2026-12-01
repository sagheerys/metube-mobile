import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/ask_pane.dart';
import '../ai/translate_bar.dart';
import '../ai/summary_tab.dart';
import '../reading/reading_parts.dart';
import '../reading/reading_screen.dart';
import 'clip_chapters.dart';
import 'subtitles.dart';
import 'transcript_openers.dart';
import 'transcript_panel_tabs.dart';
import 'transcript_sheet.dart';

/// The transcript as a panel beside a full-screen video, for the items
/// that have one, with the summary, "Ask" and the chapters as tabs
/// beside it.
MTVideoPanel? Function(PlaylistItem item) transcriptPanels(
  BuildContext context,
  MTVideoSession session,
) {
  final container = ProviderScope.containerOf(context, listen: false);
  final label = context.mtl.transcript;
  return (item) {
    final transcripts = transcriptsOf(container, item.canonicalUrl);
    if (transcripts.isEmpty) return null;
    final language = container.read(subtitlePrefsProvider).language;
    final chapters = container.read(
      clipChaptersProvider((url: item.canonicalUrl, language: language.value)),
    );
    final summary = summaryTab(
      summaryClipOf(item),
      session.seek,
      inSheet: false,
    );
    final ask = askTab(
      item.canonicalUrl,
      item.title,
      session.seek,
      inSheet: false,
    );
    return MTVideoPanel(
      icon: MTIcons.transcript,
      label: label,
      builder: (context, close) {
        TranscriptSheet transcript({bool withSummary = false}) =>
            TranscriptSheet(
              title: item.title,
              query: '',
              transcripts: transcripts,
              language: language,
              translate: translatePartsFor(item.canonicalUrl, item.title),
              position: videoPositions(session),
              stillPlaying: () =>
                  session.current?.canonicalUrl == item.canonicalUrl,
              onMoment: session.seek,
              onClose: close,
              summary: withSummary ? summary : null,
              ask: withSummary ? ask : null,
              // With chapters, the panel's own row carries the screen.
              screen: withSummary,
              onRead: (shown) => openReading(
                context,
                title: item.title,
                byline: item.uploader,
                transcript: shown,
                onMoment: session.seek,
                playback: ReadingPlayback(
                  positions: () => videoPositions(session),
                  seek: session.seek,
                  stillPlaying: () =>
                      session.current?.canonicalUrl == item.canonicalUrl,
                  playing: videoPlaying(session),
                  playPause: session.playPause,
                ),
              ),
            );
        // Without chapters the transcript carries the summary tab itself;
        // with them, the three share one row rather than nest.
        if (chapters.isEmpty) return transcript(withSummary: true);
        return TranscriptPanelTabs(
          url: item.canonicalUrl,
          transcript: transcript(),
          summary: summary,
          ask: ask,
          chapters: chapters,
          session: session,
          onClose: close,
        );
      },
    );
  };
}

/// The transcript and the summary as tabs beside the audio player on a
/// tablet, for the items that have them. They never close themselves when
/// the queue moves: the tabs are rebuilt for the next item instead.
List<MTVideoPanel> Function(PlaylistItem item) audioTranscriptPanels(
  BuildContext context,
  MTAudioHandler handler,
) {
  final container = ProviderScope.containerOf(context, listen: false);
  final label = context.mtl.transcript;
  return (item) {
    final transcripts = transcriptsOf(container, item.canonicalUrl);
    return [
      if (transcripts.isNotEmpty)
        MTVideoPanel(
          icon: MTIcons.transcript,
          label: label,
          builder: (context, close) => TranscriptSheet(
            title: item.title,
            query: '',
            transcripts: transcripts,
            language: container.read(subtitlePrefsProvider).language,
            translate: translatePartsFor(item.canonicalUrl, item.title),
            position: handler.positionStream,
            onMoment: handler.seek,
            onClose: close,
            onRead: (shown) => openReading(
              context,
              title: item.title,
              byline: item.uploader,
              transcript: shown,
              onMoment: handler.seek,
              playback: ReadingPlayback(
                positions: () => handler.positionStream,
                seek: handler.seek,
                stillPlaying: () =>
                    handler.currentItem?.canonicalUrl == item.canonicalUrl,
                playing: handler.playbackState.map((state) => state.playing),
                playPause: () => audioPlayPause(handler),
              ),
            ),
          ),
        ),
      ?summaryPanel(container, context, item, handler.seek),
      ?askPanel(container, context, item, handler.seek),
    ];
  };
}
