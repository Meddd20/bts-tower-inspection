import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static NotificationService? _instance;

  static NotificationService get instance {
    _instance ??= NotificationService._internal();
    return _instance!;
  }

  NotificationService._internal();

  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings("@mipmap/ic_launcher");
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: initSettings);

    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> showSyncFailedNotification({required int failedCount}) async {
    const androidDetails = AndroidNotificationDetails(
      "sync_channel",
      "Sync Notifications",
      channelDescription: "Notification for sync failures",
      importance: Importance.high,
      priority: Priority.high,
      icon: "@mipmap/ic_launcher",
    );

    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      id: 0,
      title: "Sync Failed",
      body: "$failedCount inspection ${failedCount > 1 ? 's' : ''} failed to sync. Tap to retry.",
      notificationDetails: details,
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
