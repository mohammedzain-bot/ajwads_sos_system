import '../core/constants/app_constants.dart';

class SafetySettings {
  final bool monitoringActive;
  final bool dropDetectionEnabled;
  final bool shakeDetectionEnabled;
  final DetectionSensitivity sensitivity;
  final int countdownSeconds;

  const SafetySettings({
    this.monitoringActive = false,
    this.dropDetectionEnabled = true,
    this.shakeDetectionEnabled = true,
    this.sensitivity = DetectionSensitivity.medium,
    this.countdownSeconds = AppConstants.defaultCountdownSeconds,
  });

  SafetySettings copyWith({
    bool? monitoringActive,
    bool? dropDetectionEnabled,
    bool? shakeDetectionEnabled,
    DetectionSensitivity? sensitivity,
    int? countdownSeconds,
  }) {
    return SafetySettings(
      monitoringActive: monitoringActive ?? this.monitoringActive,
      dropDetectionEnabled: dropDetectionEnabled ?? this.dropDetectionEnabled,
      shakeDetectionEnabled:
          shakeDetectionEnabled ?? this.shakeDetectionEnabled,
      sensitivity: sensitivity ?? this.sensitivity,
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
    );
  }
}
