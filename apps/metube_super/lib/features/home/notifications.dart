import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mt_ui/mt_ui.dart' show MTPalette;

/// Download notifications in Super (decision 2026-09-06): progress while
/// pulling, completion whose tap opens the app and highlights the item,
/// and errors. A silent channel for progress and another for the result,
/// so the phone does not ring at every percentage.
class DownloadNotifications {
  DownloadNotifications({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const progressChannelId = 'com.yasir.metubesuper.progress';
  static const resultChannelId = 'com.yasir.metubesuper.result';

  /// AI work's results, apart from the downloads' so either can be muted
  /// alone.
  static const aiChannelId = 'com.yasir.metubesuper.ai';

  /// A newer version's notice, in a channel of its own so it can be muted
  /// without losing the downloads'.
  static const updatesChannelId = 'com.yasir.metubesuper.updates';

  /// One id for it: a newer version replaces the notice instead of
  /// stacking beside it. Negative, where no task's id can land.
  static const updateId = -7402;

  /// What a tap on it carries back to the app.
  static const updatePayload = 'update:offer';

  final FlutterLocalNotificationsPlugin _plugin;

  /// Called once at startup. [onOpenItem] carries the completed item's key
  /// for the app to highlight.
  Future<void> init({void Function(String itemKey)? onOpenItem}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        // The status bar draws this icon from its alpha alone: a white
        // silhouette, like every other app's, not the coloured launcher
        // icon.
        android: AndroidInitializationSettings('@drawable/ic_stat_metube'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) onOpenItem?.call(payload);
      },
    );
  }

  /// Android 13+ requires an explicit permission; a refusal fails nothing.
  Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// [percent] of null means an **indeterminate** bar, for a phase with no
  /// percentage: waiting in the queue, adding to the server, cleaning it
  /// up.
  /// The secondary text [body] says exactly where we are: "downloading on
  /// the server" is not "pulling to your device".
  Future<void> showProgress(
    int id, {
    required String title,
    required String channelName,
    required int? percent,
    String? body,
  }) => _plugin.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        progressChannelId,
        channelName,
        importance: Importance.low,
        priority: Priority.low,
        onlyAlertOnce: true,
        showProgress: true,
        indeterminate: percent == null,
        maxProgress: 100,
        progress: (percent ?? 0).clamp(0, 100),
        ongoing: true,
        playSound: false,
      ),
    ),
  );

  Future<void> showResult(
    int id, {
    required String title,
    required String body,
    required String channelName,
    String channelId = resultChannelId,
    String? payload,
    bool isError = false,
  }) => _plugin.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        color: isError ? MTPalette.notificationError : null,
      ),
    ),
    payload: payload,
  );

  /// Whether Android lets this app notify at all. Asked before the update
  /// notice, which never requests the permission itself.
  Future<bool> allowed() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled() ??
      false;

  /// "Version 2.9.0 is available": once a version and nothing urgent, so
  /// it arrives without a sound.
  Future<void> showUpdate({
    required String title,
    required String body,
    required String channelName,
  }) => _plugin.show(
    id: updateId,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        updatesChannelId,
        channelName,
        importance: Importance.low,
        priority: Priority.low,
        playSound: false,
      ),
    ),
    payload: updatePayload,
  );

  /// The payload of the notification whose tap started the app, or null
  /// when it was opened any other way. A tap on a running app comes
  /// through [init]'s callback instead.
  Future<String?> launchPayload() async {
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch == null || !launch.didNotificationLaunchApp) return null;
    return launch.notificationResponse?.payload;
  }

  Future<void> cancel(int id) => _plugin.cancel(id: id);
}
