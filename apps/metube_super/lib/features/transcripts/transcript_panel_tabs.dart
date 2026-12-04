import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/ask_data.dart';
import '../ai/card_data.dart';
import '../screen/screen_entry.dart';
import '../screen/screen_view.dart';

enum _Tab { transcript, summary, ask, chapters, screen }

/// The transcript beside a full-screen video, with the clip's summary,
/// "Ask" and its chapters as tabs: the chapter playing lit as playback
/// moves, and a tap plays from there without leaving the picture.
class TranscriptPanelTabs extends ConsumerStatefulWidget {
  const TranscriptPanelTabs({
    super.key,
    required this.url,
    required this.transcript,
    required this.summary,
    this.ask,
    required this.chapters,
    required this.session,
    required this.onClose,
  });

  final String url;

  /// The transcript panel, which carries its own close button.
  final Widget transcript;

  /// The summary, shown as a tab once it applies to the clip.
  final Widget Function(ScrollController scroll) summary;

  /// Questions about the clip, a tab once they are offered; null hides it.
  final Widget Function(ScrollController scroll)? ask;
  final List<MTChapter> chapters;
  final MTVideoSession session;
  final VoidCallback onClose;

  @override
  ConsumerState<TranscriptPanelTabs> createState() =>
      _TranscriptPanelTabsState();
}

class _TranscriptPanelTabsState extends ConsumerState<TranscriptPanelTabs> {
  _Tab _tab = _Tab.transcript;
  final _summaryScroll = ScrollController();
  final _askScroll = ScrollController();
  final _screenScroll = ScrollController();

  @override
  void dispose() {
    _summaryScroll.dispose();
    _askScroll.dispose();
    _screenScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.mtl;
    final withSummary = ref.watch(summaryShownProvider(widget.url));
    final withAsk = widget.ask != null && ref.watch(askOfferedProvider);
    final withScreen = screenShown(ref, widget.url);
    final tab = switch (_tab) {
      _Tab.summary when !withSummary => _Tab.transcript,
      _Tab.ask when !withAsk => _Tab.transcript,
      _Tab.screen when !withScreen => _Tab.transcript,
      final chosen => chosen,
    };
    MTPanelTab chip(_Tab of, MTIconData icon, String label) => MTPanelTab(
      icon: icon,
      label: label,
      selected: tab == of,
      onTap: () => setState(() => _tab = of),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            MTSpace.lg,
            MTSpace.md,
            MTSpace.lg,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: MTSpace.xs,
                  runSpacing: MTSpace.xs,
                  children: [
                    chip(_Tab.transcript, MTIcons.transcript, l10n.transcript),
                    if (withSummary)
                      chip(_Tab.summary, MTIcons.summary, l10n.aiSummary),
                    if (withAsk) chip(_Tab.ask, MTIcons.help, l10n.askTab),
                    chip(
                      _Tab.chapters,
                      MTIcons.list,
                      mtMetaLine([
                        l10n.desktopChapters,
                        '${widget.chapters.length}',
                      ]),
                    ),
                    if (withScreen)
                      chip(_Tab.screen, MTIcons.screenText, l10n.screenTab),
                  ],
                ),
              ),
              // The transcript has a close button of its own.
              if (tab != _Tab.transcript)
                IconButton(
                  onPressed: widget.onClose,
                  tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                  icon: const MTIcon(MTIcons.close),
                ),
            ],
          ),
        ),
        Expanded(
          child: switch (tab) {
            _Tab.transcript => widget.transcript,
            _Tab.summary => Padding(
              padding: const EdgeInsets.all(MTSpace.lg),
              child: widget.summary(_summaryScroll),
            ),
            _Tab.ask => Padding(
              padding: const EdgeInsets.all(MTSpace.lg),
              child: widget.ask!(_askScroll),
            ),
            _Tab.screen => Padding(
              padding: const EdgeInsets.all(MTSpace.lg),
              child: ScreenView(
                url: widget.url,
                onMoment: widget.session.seek,
                scroll: _screenScroll,
              ),
            ),
            _Tab.chapters => SingleChildScrollView(
              padding: const EdgeInsets.all(MTSpace.lg),
              child: ListenableBuilder(
                listenable: widget.session,
                builder: (context, _) => MTChapterRows(
                  chapters: widget.chapters,
                  current: mtChapterAt(
                    widget.chapters,
                    widget.session.position,
                  ),
                  onSeek: widget.session.seek,
                ),
              ),
            ),
          },
        ),
      ],
    );
  }
}
