import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/ai_ends.dart';
import 'package:metube_super/features/ai/ai_notices.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/home/download_watcher.dart';
import 'package:metube_super/features/home/notifications.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

typedef _Shown = ({
  int id,
  String title,
  String body,
  String channelId,
  String? payload,
  bool isError,
});

class _Notices extends DownloadNotifications {
  final shown = <_Shown>[];

  @override
  Future<void> showResult(
    int id, {
    required String title,
    required String body,
    required String channelName,
    String channelId = DownloadNotifications.resultChannelId,
    String? payload,
    bool isError = false,
  }) async => shown.add((
    id: id,
    title: title,
    body: body,
    channelId: channelId,
    payload: payload,
    isError: isError,
  ));
}

void main() {
  late _Notices notices;
  late MemoryKeyValueStore prefs;
  late ProviderContainer c;

  setUp(() {
    notices = _Notices();
    prefs = MemoryKeyValueStore();
    c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(prefs),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(
          const SuperSettings(themeMode: ThemeMode.system, localeCode: 'en'),
        ),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_test.log'),
        ),
        notificationsProvider.overrideWithValue(notices),
      ],
    );
    addTearDown(c.dispose);
    c.read(aiNoticesProvider);
  });

  Future<void> away(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
  }

  Future<void> end(
    AiWork work, {
    int seconds = 40,
    AiFailure? failure,
    String? language,
  }) async {
    c
        .read(aiEndsProvider.notifier)
        .report(
          work,
          canonicalUrl: 'https://youtu.be/k',
          title: 'Mechanical Keyboards, Explained',
          started: DateTime.now().subtract(Duration(seconds: seconds)),
          failure: failure,
          language: language,
        );
    await pumpEventQueue();
  }

  testWidgets('**the guard**: a long translation that ends while the user '
      'is away says so on its own channel, and its tap opens the text', (
    tester,
  ) async {
    await away(tester);
    await tester.runAsync(() => end(AiWork.translate, language: 'ar'));
    expect(notices.shown, hasLength(1));
    final n = notices.shown.single;
    expect(n.title, contains('Translated'));
    expect(n.title, contains('Mechanical Keyboards, Explained'));
    expect(n.channelId, DownloadNotifications.aiChannelId);
    expect(n.payload, 'ai:text:https://youtu.be/k');
    expect(n.isError, isFalse);
    expect(n.id, isNot(1), reason: "1 is the foreground service's own");
  });

  testWidgets('**the guard**: a short one says nothing; a failure says why '
      'however short; a stop the user made says nothing', (tester) async {
    await away(tester);
    await tester.runAsync(() async {
      await end(AiWork.summary, seconds: 6);
      expect(notices.shown, isEmpty);
      await end(
        AiWork.summary,
        seconds: 3,
        failure: AiFailure(AiFailureKind.outOfCredit),
      );
      expect(notices.shown.single.isError, isTrue);
      expect(notices.shown.single.payload, 'ai:summary:https://youtu.be/k');
      await end(AiWork.translate, failure: AiFailure(AiFailureKind.cancelled));
      await end(
        AiWork.translate,
        failure: AiFailure(
          AiFailureKind.blockedBySetting,
          blockedBy: AiBlockedBy.aiOff,
        ),
      );
      expect(notices.shown, hasLength(1));
    });
  });

  testWidgets('nothing while the app is in front, or with the switch off', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.runAsync(() => end(AiWork.hear));
    expect(notices.shown, isEmpty, reason: 'the user is looking');
    await away(tester);
    await tester.runAsync(() async {
      await c.read(aiProviderStoreProvider).setNoticesOn(false);
      await end(AiWork.hear, failure: AiFailure(AiFailureKind.unreachable));
    });
    expect(notices.shown, isEmpty);
  });
}
