import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../core/constants/app_constants.dart';
import 'sensor_service.dart';
import 'settings_storage_service.dart';

@pragma('vm:entry-point')
void startSosForegroundCallback() {
  FlutterForegroundTask.setTaskHandler(SosSensorTaskHandler());
}

class SosSensorTaskHandler extends TaskHandler {
  final SensorService _sensorService = SensorService();

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    final storage = SettingsStorageService();
    final settings = await storage.loadSettings();

    _sensorService.startMonitoring(
      dropEnabled: settings.dropDetectionEnabled,
      shakeEnabled: settings.shakeDetectionEnabled,
      sensitivity: settings.sensitivity,
      onTrigger: (triggerType) {
        FlutterForegroundTask.sendDataToMain({
          'trigger': triggerType.name,
        });
        // Bring app to foreground so the user sees the SOS countdown screen
        FlutterForegroundTask.launchApp();
      },
    );
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Keep foreground service alive; sensor streams run continuously while service lives
  }

  @override
  void onReceiveData(Object data) {
    if (data is Map) {
      final dropEnabled = data['dropEnabled'] as bool? ?? true;
      final shakeEnabled = data['shakeDetectionEnabled'] as bool? ?? true;
      final sensIndex = data['sensitivity'] as int? ?? 1;
      final sensitivity = DetectionSensitivity.values[
          sensIndex.clamp(0, DetectionSensitivity.values.length - 1)];

      _sensorService.updateConfig(
        dropEnabled: dropEnabled,
        shakeEnabled: shakeEnabled,
        sensitivity: sensitivity,
      );
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    _sensorService.stopMonitoring();
  }
}

class BackgroundMonitoringService {
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'aurasafe_foreground_monitoring',
        channelName: 'AuraSafe Background Safety Monitoring',
        channelDescription:
            'Keeps drop & shake detection active when the app is minimized.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );
    _initialized = true;
  }

  Future<bool> start({
    required bool dropEnabled,
    required bool shakeEnabled,
  }) async {
    if (kIsWeb) return false;
    await init();

    // Ask Android to exempt from aggressive battery optimization if needed
    if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
      await FlutterForegroundTask.requestIgnoreBatteryOptimization();
    }

    final modes = <String>[
      if (dropEnabled) 'Drop',
      if (shakeEnabled) 'Shake',
    ].join(' & ');

    final isRunning = await FlutterForegroundTask.isRunningService;
    if (isRunning) {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'AuraSafe SOS Monitoring Active',
        notificationText: 'Watching $modes sensors in background',
      );
      return true;
    }

    final result = await FlutterForegroundTask.startService(
      serviceId: 256,
      notificationTitle: 'AuraSafe SOS Monitoring Active',
      notificationText: 'Watching $modes sensors in background',
      callback: startSosForegroundCallback,
    );

    return result is ServiceRequestSuccess;
  }

  Future<void> updateConfig({
    required bool dropEnabled,
    required bool shakeEnabled,
    required DetectionSensitivity sensitivity,
  }) async {
    if (kIsWeb) return;
    if (await FlutterForegroundTask.isRunningService) {
      FlutterForegroundTask.sendDataToTask({
        'dropEnabled': dropEnabled,
        'shakeDetectionEnabled': shakeEnabled,
        'sensitivity': sensitivity.index,
      });

      final modes = <String>[
        if (dropEnabled) 'Drop',
        if (shakeEnabled) 'Shake',
      ].join(' & ');
      await FlutterForegroundTask.updateService(
        notificationTitle: 'AuraSafe SOS Monitoring Active',
        notificationText: 'Watching $modes sensors in background',
      );
    }
  }

  Future<void> stop() async {
    if (kIsWeb) return;
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }
}
