// lib/core/location/location_service.dart
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CoordinatesSnapshot {
  const CoordinatesSnapshot({
    required this.latitude,
    required this.longitude,
    this.isFallback = false,
  });

  final double latitude;
  final double longitude;
  final bool isFallback;
}

class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  static const _latKey = 'cached_latitude';
  static const _lngKey = 'cached_longitude';

  // إحداثيات احتياطية (القاهرة) عند تعذر GPS وعدم وجود موقع محفوظ.
  static const CoordinatesSnapshot defaultLocation = CoordinatesSnapshot(
    latitude: 30.0444,
    longitude: 31.2357,
    isFallback: true,
  );

  Future<CoordinatesSnapshot> getCurrentOrCachedLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return await _getCachedOrDefault();
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return await _getCachedOrDefault();
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      await _cache(position.latitude, position.longitude);
      return CoordinatesSnapshot(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return _getCachedOrDefault();
    }
  }

  Future<void> _cache(double lat, double lng) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_latKey, lat);
    await prefs.setDouble(_lngKey, lng);
  }

  Future<CoordinatesSnapshot> _getCachedOrDefault() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(_latKey);
    final lng = prefs.getDouble(_lngKey);
    if (lat != null && lng != null) {
      return CoordinatesSnapshot(latitude: lat, longitude: lng);
    }
    return defaultLocation;
  }

  double distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }
}
