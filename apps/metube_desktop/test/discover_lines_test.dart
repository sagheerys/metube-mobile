import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/features/discover/discover_lines.dart';
import 'package:metube_desktop/router.dart';
import 'package:mt_ui/mt_ui.dart';

/// What "Discover MeTube Ember" lists.
void main() {
  for (final code in ['en', 'ar']) {
    test('**the guard**: the AI features lead the list, each with a line '
        'and the page that sets it up ($code)', () async {
      final l = await MTLocalizations.delegate.load(Locale(code));
      final went = <String>[];
      final groups = discoverGroups(l, go: went.add, shortcuts: () {});
      final (title, lines) = groups.first;
      expect(title, l.settingsGroupAi);
      expect(
        [for (final line in lines) line.title],
        [
          l.aiTaskSummary,
          l.aiTaskQuestions,
          l.aiTaskTranslation,
          l.aiTaskTags,
          l.aiProviderTitle,
          l.desktopSpeechTitle,
          l.desktopScreenTitle,
          l.desktopAssistantTitle,
        ],
      );
      expect(lines.every((line) => line.line.trim().isNotEmpty), isTrue);

      for (final line in lines) {
        line.tryIt?.call();
      }
      // A summary and a question are asked on a clip, not in a settings
      // page, so trying those two lines goes nowhere.
      expect(went, [
        EmberSettingsPane.translation.route,
        EmberSettingsPane.autoTags.route,
        EmberSettingsPane.provider.route,
        EmberSettingsPane.speech.route,
        EmberSettingsPane.screen.route,
        EmberSettingsPane.assistant.route,
      ]);
    });
  }

  test('what was listed before is still listed', () async {
    final l = await MTLocalizations.delegate.load(const Locale('en'));
    final groups = discoverGroups(l, go: (_) {}, shortcuts: () {});
    expect(
      [for (final (title, _) in groups) title],
      [
        l.settingsGroupAi,
        l.desktopDiscoverWatching,
        l.desktopDiscoverSaid,
        l.desktopDiscoverLibrary,
        l.desktopDiscoverAdding,
      ],
    );
    expect(groups.skip(1).expand((g) => g.$2), hasLength(17));
  });
}
