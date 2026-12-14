import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/safety_settings.dart';

class SettingsStorageService {
  static const _keyMonitoring = 'monitoring_active';
  static const _keyDrop = 'drop_detection_enabled';
  static const _keyShake = 'shake_detection_enabled';
  static const _keySensitivity = 'detection_sensitivity';
  static const _keyCountdown = 'countdown_seconds';

  Future<SafetySettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final sensIndex = prefs.getInt(_keySensitivity) ?? 1;
    final sensitivity = DetectionSensitivity.values[
        sensIndex.clamp(0, DetectionSensitivity.values.length - 1)];

    return SafetySettings(
      monitoringActive: prefs.getBool(_keyMonitoring) ?? false,
      dropDetectionEnabled: prefs.getBool(_keyDrop) ?? true,
      shakeDetectionEnabled: prefs.getBool(_keyShake) ?? true,
      sensitivity: sensitivity,
      countdownSeconds:
          prefs.getInt(_keyCountdown) ?? AppConstants.defaultCountdownSeconds,
    );
  }

  Future<void> saveSettings(SafetySettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyMonitoring, settings.monitoringActive);
    await prefs.setBool(_keyDrop, settings.dropDetectionEnabled);
    await prefs.setBool(_keyShake, settings.shakeDetectionEnabled);
    await prefs.setInt(_keySensitivity, settings.sensitivity.index);
    await prefs.setInt(_keyCountdown, settings.countdownSeconds);
  }
}
