// lib/features/mosques/services/mosques_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:sakina_app/core/location/location_service.dart';
import 'package:sakina_app/features/mosques/data/mosque_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class MosquesService {
  MosquesService._();
  static final MosquesService instance = MosquesService._();

  static const _cacheKey = 'cached_nearby_mosques_v1';

  Future<MosquesResult> fetchNearbyMosques({int radiusMeters = 3000}) async {
    final loc = await LocationService.instance.getCurrentOrCachedLocation();
    final query = '''
[out:json][timeout:12];
(
  node["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,${loc.latitude},${loc.longitude});
  way["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,${loc.latitude},${loc.longitude});
);
out center 30;
''';
    try {
      final uri = Uri.https('overpass-api.de', '/api/interpreter', {'data': query});
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw Exception('تعذر الاتصال بخدمة الخرائط.');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final elements = (decoded['elements'] as List<dynamic>? ?? []);
      final mosques = <Mosque>[];

      for (final raw in elements) {
        final map = raw as Map<String, dynamic>;
        final tags = (map['tags'] as Map<String, dynamic>? ?? {});
        final center = map['center'] as Map<String, dynamic>?;
        final lat = (map['lat'] ?? center?['lat']) as num?;
        final lng = (map['lon'] ?? center?['lon']) as num?;
        if (lat == null || lng == null) continue;

        final name = (tags['name:ar'] ?? tags['name'] ?? 'مسجد').toString();
        final distance = LocationService.instance.distanceMeters(
          startLat: loc.latitude,
          startLng: loc.longitude,
          endLat: lat.toDouble(),
          endLng: lng.toDouble(),
        );

        mosques.add(
          Mosque(
            name: name,
            latitude: lat.toDouble(),
            longitude: lng.toDouble(),
            distanceMeters: distance,
            address: tags['addr:street']?.toString(),
          ),
        );
      }

      mosques.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
      await _saveCache(mosques);

      return MosquesResult(
        mosques: mosques,
        radiusMeters: radiusMeters,
        isFallbackLocation: loc.isFallback,
      );
    } catch (_) {
      final cached = await _loadCache();
      if (cached.isNotEmpty) {
        return MosquesResult(
          mosques: cached,
          radiusMeters: radiusMeters,
          isFallbackLocation: loc.isFallback,
          fromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<void> _saveCache(List<Mosque> mosques) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cacheKey,
      jsonEncode(mosques.map((m) => m.toJson()).toList()),
    );
  }

  Future<List<Mosque>> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Mosque.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> openInMaps(Mosque mosque) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${mosque.latitude},${mosque.longitude}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
