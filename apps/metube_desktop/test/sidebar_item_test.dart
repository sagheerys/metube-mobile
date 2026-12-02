import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/router.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:metube_desktop/shell/sidebar_items.dart';
import 'package:mt_ui/mt_ui.dart';

void main() {
  chosenPlaceGuards();

  testWidgets('**the guard**: a full sidebar line squeezed mid-animation '
      'shows its icon alone rather than overflow', (tester) async {
    for (final width in [80.0, 100.0, 120.0, 140.0, 240.0]) {
      await tester.pumpWidget(
        MTDesktopApp(
          child: MaterialApp(
            theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: SidebarItem(
                    icon: MTIcons.folder,
                    label: 'Homelab recordings',
                    narrow: false,
                    selected: false,
                    depth: 2,
                    trailing: '128',
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: 'at $width');
    }
  });
}

/// **The guard**: the place you are in shows its icon filled, as the
/// phones' bar does; every other place keeps its outline.
void chosenPlaceGuards() {
  Finder glyph(MTIconData icon) =>
      find.byWidgetPredicate((w) => w is MTIcon && w.icon == icon);

  Future<void> sidebar(WidgetTester tester, EmberPlace current) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [serverConfigProvider.overrideWithValue(null)],
        child: MTDesktopApp(
          child: MaterialApp(
            theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
            localizationsDelegates: MTLocalizations.localizationsDelegates,
            supportedLocales: MTLocalizations.supportedLocales,
            home: Scaffold(
              body: SizedBox(
                height: 800,
                child: EmberSidebar(
                  narrow: false,
                  current: current,
                  onGo: (_) {},
                  folders: const [(path: 'Kids', count: 3, depth: 0)],
                  currentFolder: 'Kids',
                  onFolder: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const places = {
    EmberPlace.library: (MTIcons.library, MTIcons.libraryFill),
    EmberPlace.favorites: (MTIcons.favorite, MTIcons.favoriteOn),
    EmberPlace.offline: (MTIcons.offline, MTIcons.offlineFill),
    EmberPlace.playlists: (MTIcons.queue, MTIcons.queueFill),
    EmberPlace.channels: (MTIcons.subscriptions, MTIcons.subscriptionsFill),
    EmberPlace.settings: (MTIcons.settings, MTIcons.settingsFill),
  };

  testWidgets('a chosen place fills its icon, the others keep outlines', (
    tester,
  ) async {
    for (final current in places.keys) {
      await sidebar(tester, current);
      for (final MapEntry(key: place, value: (outline, filled))
          in places.entries) {
        final chosen = place == current;
        expect(
          glyph(filled),
          chosen ? findsOneWidget : findsNothing,
          reason: '$place while on $current',
        );
        expect(
          glyph(outline),
          chosen ? findsNothing : findsOneWidget,
          reason: '$place while on $current',
        );
      }
    }
  });

  testWidgets('the folder the library is filtered by fills too', (
    tester,
  ) async {
    await sidebar(tester, EmberPlace.library);
    expect(glyph(MTIcons.folderFill), findsOneWidget);
    expect(glyph(MTIcons.folder), findsNothing);
  });

  testWidgets('a line given no filled face keeps its outline when chosen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MTDesktopApp(
        child: MaterialApp(
          theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
          home: Scaffold(
            body: SizedBox(
              width: 240,
              child: SidebarItem(
                icon: MTIcons.search,
                label: 'Saved',
                narrow: false,
                selected: true,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(glyph(MTIcons.search), findsOneWidget);
  });
}
