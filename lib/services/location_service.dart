import 'package:geolocator/geolocator.dart';

class LocationResult {
  final double? latitude;
  final double? longitude;
  final String? mapsUrl;
  final String? error;

  const LocationResult({
    this.latitude,
    this.longitude,
    this.mapsUrl,
    this.error,
  });

  bool get hasLocation => latitude != null && longitude != null;
}

class LocationService {
  Future<bool> hasLocationPermission() async {
    final status = await Geolocator.checkPermission();
    return status == LocationPermission.always ||
        status == LocationPermission.whileInUse;
  }

  Future<LocationPermission> requestLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationPermission.denied;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission;
  }

  Future<LocationResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          error: 'Location services (GPS) are turned off on this device.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationResult(
          error: 'Location permission was denied. Enable it in Settings.',
        );
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (_) {
        // Fallback to last known position if GPS fix times out indoors
        position = await Geolocator.getLastKnownPosition();
      }

      if (position == null) {
        return const LocationResult(
          error: 'Unable to acquire GPS coordinates right now.',
        );
      }

      final lat = position.latitude;
      final lng = position.longitude;
      return LocationResult(
        latitude: lat,
        longitude: lng,
        mapsUrl: buildGoogleMapsUrl(lat, lng),
      );
    } catch (e) {
      return LocationResult(error: 'Location error: $e');
    }
  }

  static String buildGoogleMapsUrl(double lat, double lng) {
    return 'https://maps.google.com/?q=$lat,$lng';
  }
}
