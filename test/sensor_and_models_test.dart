import 'package:flutter_test/flutter_test.dart';
import 'package:women_safety_sos/core/constants/app_constants.dart';
import 'package:women_safety_sos/models/safety_settings.dart';
import 'package:women_safety_sos/services/location_service.dart';

void main() {
  group('LocationService', () {
    test('builds valid Google Maps URL from coordinates', () {
      final url = LocationService.buildGoogleMapsUrl(12.971598, 77.594566);
      expect(url, 'https://maps.google.com/?q=12.971598,77.594566');
    });
  });

  group('SafetySettings', () {
    test('copyWith updates fields while preserving defaults', () {
      const initial = SafetySettings();
      expect(initial.countdownSeconds, AppConstants.defaultCountdownSeconds);
      expect(initial.dropDetectionEnabled, true);
      expect(initial.shakeDetectionEnabled, true);

      final updated = initial.copyWith(
        countdownSeconds: 15,
        sensitivity: DetectionSensitivity.low,
      );
      expect(updated.countdownSeconds, 15);
      expect(updated.sensitivity, DetectionSensitivity.low);
      expect(updated.dropDetectionEnabled, true);
    });
  });
}
