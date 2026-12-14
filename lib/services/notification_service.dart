import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const int _monitoringNotifId = 1001;
  static const int _sosNotifId = 2001;

  Future<void> init() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  Future<void> showMonitoringActiveNotification({
    required bool dropEnabled,
    required bool shakeEnabled,
  }) async {
    await init();
    final activeModes = <String>[
      if (dropEnabled) 'Drop Detection',
      if (shakeEnabled) 'Shake Detection',
    ];
    final body = activeModes.isEmpty
        ? 'Safety monitoring is active while app is running.'
        : 'Active: ${activeModes.join(' & ')} (while app is active)';

    const androidDetails = AndroidNotificationDetails(
      'safety_monitoring_channel',
      'Safety Monitoring',
      channelDescription:
          'Visible indicator when automatic SOS sensor monitoring is active.',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
    );

    await _plugin.show(
      _monitoringNotifId,
      'AuraSafe SOS Monitoring Active',
      body,
      const NotificationDetails(android: androidDetails),
    );
  }

  Future<void> cancelMonitoringNotification() async {
    await _plugin.cancel(_monitoringNotifId);
  }

  Future<void> showSosAlertNotification({
    required String title,
    required String body,
  }) async {
    await init();
    const androidDetails = AndroidNotificationDetails(
      'sos_alerts_channel',
      'Emergency SOS Alerts',
      channelDescription: 'Notifications for triggered SOS alerts and countdowns.',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
    );

    await _plugin.show(
      _sosNotifId,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  }
}
