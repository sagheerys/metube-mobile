import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import 'features/ai/auto_tags_screen.dart';
import 'features/ai/questions_screen.dart';
import 'features/ai/summary_screen.dart';
import 'features/ai/translate_screen.dart';
import 'features/audio/audio_screen.dart';
import 'features/batch/batch_screen.dart';
import 'features/settings/language_screen.dart';
import 'features/library/library_screen.dart';
import 'features/player/player_screen.dart';
import 'features/player/reels_screen.dart';
import 'features/playlists/playlist_add_clips.dart';
import 'features/playlists/playlist_add_clips_screen.dart';
import 'features/playlists/playlist_details_screen.dart';
import 'features/playlists/playlists_screen.dart';
import 'features/settings/settings_page.dart';
import 'features/settings/settings_screen.dart';
import 'features/settings/settings_sections.dart';
import 'features/shell/shell_screen.dart';
import 'features/star/star_ask_prompt.dart';
import 'features/subscriptions/channel_page.dart';
import 'features/transcripts/manage/manage_screen.dart';

/// The single route table. No direct Navigator.push.
final router = GoRouter(
  // Tells the shell what has opened above it so it can hide the floating
  // add button, which used to be drawn over every bottom sheet and dialog,
  // covering their content (field report).
  observers: [MTRouteDepth.instance],
  routes: [
    StatefulShellRoute(
      builder: (context, state, navigationShell) =>
          ShellScreen(navigationShell: navigationShell),
      // The sections fade into one another rather than cut.
      navigatorContainerBuilder: (context, navigationShell, children) =>
          MTTabStack(index: navigationShell.currentIndex, children: children),
      branches: [
        StatefulShellBranch(
          routes: [
            // The library is where the star question may open, once
            // downloads have finished and nothing stands over it.
            GoRoute(
              path: '/',
              builder: (_, _) => const StarAskPrompt(child: LibraryScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/playlists',
              builder: (_, _) => const PlaylistsScreen(),
              routes: [
                // Before ":id", which would take "channel" for a playlist.
                GoRoute(
                  path: 'channel/:id',
                  builder: (_, state) =>
                      ChannelPage(id: state.pathParameters['id']!),
                ),
                GoRoute(
                  path: ':id',
                  builder: (_, state) => PlaylistDetailsScreen(
                    playlistId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (_, _) => const SettingsScreen(),
              routes: [
                // **A route per section, not a fourth tab**: the shell's
                // three destinations are wired into every "is this
                // settings?" check in the app, and each address lets a
                // message open the page that fixes its problem.
                for (final pane in SettingsPane.values)
                  GoRoute(
                    path: pane.name,
                    builder: (_, _) => SettingsPage(pane),
                    routes: [
                      if (pane == SettingsPane.subscriptions)
                        GoRoute(
                          path: 'channel/:id',
                          builder: (_, state) =>
                              ChannelPage(id: state.pathParameters['id']!),
                        ),
                      if (pane == SettingsPane.provider)
                        GoRoute(
                          path: 'autoTags',
                          builder: (_, _) => const AutoTagsScreen(),
                        ),
                      if (pane == SettingsPane.provider)
                        GoRoute(
                          path: 'translation',
                          builder: (_, _) => const TranslateScreen(),
                        ),
                      if (pane == SettingsPane.transcripts)
                        GoRoute(
                          path: 'manage',
                          builder: (_, _) => const TranscriptsManageScreen(),
                        ),
                      if (pane == SettingsPane.provider)
                        GoRoute(
                          path: 'summary',
                          builder: (_, _) => const SummaryScreen(),
                        ),
                      if (pane == SettingsPane.provider)
                        GoRoute(
                          path: 'questions',
                          builder: (_, _) => const QuestionsScreen(),
                        ),
                    ],
                  ),
                GoRoute(
                  path: 'language',
                  builder: (_, _) => const LanguageScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    // The batch screen: the URL is passed through `extra` by automatic
    // routing.
    GoRoute(
      path: '/batch',
      builder: (_, state) =>
          BatchScreen(playlistUrl: (state.extra ?? '').toString()),
    ),
    // Choosing clips for a playlist, over the whole shell: its add bar
    // sits where the mini player and the add-link button would.
    GoRoute(
      path: playlistAddClipsRoute,
      builder: (_, state) =>
          PlaylistAddClipsScreen(playlistId: state.pathParameters['id']!),
    ),
    GoRoute(path: '/player', builder: (_, _) => const PlayerScreen()),
    GoRoute(path: '/reels', builder: (_, _) => const ReelsScreen()),
    // **The audio screen rises out of the mini player like a sheet** and is
    // dragged down to return to it (requested 2026-09-04), rather than the
    // horizontal slide used for every other route, because the relationship
    // here is "expanding" rather than "going deeper".
    GoRoute(
      path: '/audio',
      pageBuilder: (_, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: const AudioScreen(),
        // **Non-opaque**: what is beneath stays drawn, so dragging it down
        // shows the cover and the mini player behind it rather than a black
        // background (reported with a screenshot 2026-09-04).
        opaque: false,
        transitionDuration: MTMotion.sheetPage,
        reverseTransitionDuration: MTMotion.leave,
        transitionsBuilder: mtSheetPageTransition,
      ),
    ),
  ],
);
