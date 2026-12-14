class AppConstants {
  static const String appName = 'AuraSafe SOS';
  static const String appTagline = 'Personal Safety & Instant Emergency Response';

  // Email specification
  static const String sosEmailSubject =
      'EMERGENCY SOS ALERT - IMMEDIATE ATTENTION REQUIRED';

  // Default sensor & countdown values
  static const int defaultCountdownSeconds = 10;
  static const int minCountdownSeconds = 5;
  static const int maxCountdownSeconds = 20;

  // Sensor safety disclaimers
  static const String sensorDisclaimer =
      'Sensor-based drop and shake detection are assistive safety features and '
      'cannot guarantee detection of every emergency. Monitoring may also be '
      'paused by Android battery optimization or when the operating system '
      'suspends the app in the background. Always use the manual SOS button '
      'when possible.';
}

enum DetectionSensitivity {
  low('Low', 'Fewer false alarms; requires stronger impact or shake'),
  medium('Medium', 'Balanced detection for everyday carry'),
  high('High', 'Most sensitive; may trigger on sudden movements');

  const DetectionSensitivity(this.label, this.description);
  final String label;
  final String description;
}

enum SosTriggerType {
  manual('Manual SOS'),
  phoneDrop('Phone Drop'),
  shake('Shake Detection');

  const SosTriggerType(this.label);
  final String label;
}
