import 'dart:async';
import 'dart:math' as math;
import 'package:sensors_plus/sensors_plus.dart';
import '../core/constants/app_constants.dart';

typedef TriggerCallback = void Function(SosTriggerType triggerType);

class SensorService {
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;

  bool _isMonitoring = false;
  bool _dropEnabled = true;
  bool _shakeEnabled = true;
  DetectionSensitivity _sensitivity = DetectionSensitivity.medium;

  // Drop detection state
  DateTime? _freeFallStart;
  DateTime? _lastFreeFallSeen;
  double _latestGyroMagnitude = 0.0;

  // Shake detection state
  final List<DateTime> _shakePeaks = [];
  DateTime? _lastShakePeak;

  // Cooldown to prevent duplicate triggers
  DateTime? _lastTriggerTime;
  static const Duration _triggerCooldown = Duration(seconds: 12);

  bool get isMonitoring => _isMonitoring;

  void updateConfig({
    required bool dropEnabled,
    required bool shakeEnabled,
    required DetectionSensitivity sensitivity,
  }) {
    _dropEnabled = dropEnabled;
    _shakeEnabled = shakeEnabled;
    _sensitivity = sensitivity;
  }

  void startMonitoring({
    required bool dropEnabled,
    required bool shakeEnabled,
    required DetectionSensitivity sensitivity,
    required TriggerCallback onTrigger,
  }) {
    updateConfig(
      dropEnabled: dropEnabled,
      shakeEnabled: shakeEnabled,
      sensitivity: sensitivity,
    );

    if (_isMonitoring) return;
    _isMonitoring = true;
    _resetDetectionState();

    // Use SensorInterval.uiInterval (~16-20ms) to balance responsiveness and battery life
    _accelSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.uiInterval,
    ).listen(
      (event) => _handleAccelerometer(event, onTrigger),
      onError: (_) {},
      cancelOnError: false,
    );

    _gyroSub = gyroscopeEventStream(
      samplingPeriod: SensorInterval.uiInterval,
    ).listen(
      (event) {
        _latestGyroMagnitude = math.sqrt(
          event.x * event.x + event.y * event.y + event.z * event.z,
        );
      },
      onError: (_) {},
      cancelOnError: false,
    );
  }

  void stopMonitoring() {
    _accelSub?.cancel();
    _gyroSub?.cancel();
    _accelSub = null;
    _gyroSub = null;
    _isMonitoring = false;
    _resetDetectionState();
  }

  void _resetDetectionState() {
    _freeFallStart = null;
    _lastFreeFallSeen = null;
    _latestGyroMagnitude = 0.0;
    _shakePeaks.clear();
    _lastShakePeak = null;
  }

  void _handleAccelerometer(
    AccelerometerEvent event,
    TriggerCallback onTrigger,
  ) {
    final now = DateTime.now();
    if (_lastTriggerTime != null &&
        now.difference(_lastTriggerTime!) < _triggerCooldown) {
      return;
    }

    final magnitude = math.sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );

    if (_dropEnabled && _checkDrop(magnitude, now)) {
      _lastTriggerTime = now;
      _resetDetectionState();
      onTrigger(SosTriggerType.phoneDrop);
      return;
    }

    if (_shakeEnabled && _checkShake(magnitude, now)) {
      _lastTriggerTime = now;
      _resetDetectionState();
      onTrigger(SosTriggerType.shake);
    }
  }

  bool _checkDrop(double magnitude, DateTime now) {
    final double freeFallThreshold;
    final double impactThreshold;
    final double gyroThreshold;

    switch (_sensitivity) {
      case DetectionSensitivity.low:
        freeFallThreshold = 2.8;
        impactThreshold = 26.0;
        gyroThreshold = 5.0;
        break;
      case DetectionSensitivity.medium:
        freeFallThreshold = 3.8;
        impactThreshold = 21.5;
        gyroThreshold = 3.8;
        break;
      case DetectionSensitivity.high:
        freeFallThreshold = 4.6;
        impactThreshold = 17.5;
        gyroThreshold = 2.8;
        break;
    }

    // 1. Detect free-fall phase (near 0g)
    if (magnitude < freeFallThreshold) {
      _freeFallStart ??= now;
      if (now.difference(_freeFallStart!).inMilliseconds >= 80) {
        _lastFreeFallSeen = now;
      }
      return false;
    } else {
      _freeFallStart = null;
    }

    // 2. Detect impact spike or strong rotational tumble shortly after free-fall
    if (_lastFreeFallSeen != null) {
      final elapsedMs = now.difference(_lastFreeFallSeen!).inMilliseconds;
      if (elapsedMs > 900) {
        _lastFreeFallSeen = null;
        return false;
      }

      final hasImpact = magnitude > impactThreshold;
      final hasTumble = _latestGyroMagnitude > gyroThreshold;
      if (hasImpact || (magnitude > 15.0 && hasTumble)) {
        return true;
      }
    }

    return false;
  }

  bool _checkShake(double magnitude, DateTime now) {
    final double deltaThreshold;
    final int requiredPeaks;

    switch (_sensitivity) {
      case DetectionSensitivity.low:
        deltaThreshold = 18.0;
        requiredPeaks = 5;
        break;
      case DetectionSensitivity.medium:
        deltaThreshold = 14.0;
        requiredPeaks = 4;
        break;
      case DetectionSensitivity.high:
        deltaThreshold = 10.5;
        requiredPeaks = 3;
        break;
    }

    final deltaFromGravity = (magnitude - 9.81).abs();
    if (deltaFromGravity > deltaThreshold) {
      if (_lastShakePeak == null ||
          now.difference(_lastShakePeak!).inMilliseconds >= 150) {
        _lastShakePeak = now;
        _shakePeaks.add(now);
      }
    }

    // Keep only peaks within the last 1.5 seconds
    _shakePeaks.removeWhere(
      (t) => now.difference(t).inMilliseconds > 1500,
    );

    return _shakePeaks.length >= requiredPeaks;
  }
}
