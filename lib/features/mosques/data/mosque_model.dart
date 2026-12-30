// lib/features/mosques/data/mosque_model.dart
class Mosque {
  const Mosque({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    this.address,
  });

  final String name;
  final double latitude;
  final double longitude;
  final double distanceMeters;
  final String? address;

  String get formattedDistance {
    if (distanceMeters >= 1000) {
      return '${(distanceMeters / 1000).toStringAsFixed(1)} كم';
    }
    return '${distanceMeters.round()} م';
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'distanceMeters': distanceMeters,
        'address': address,
      };

  factory Mosque.fromJson(Map<String, dynamic> json) => Mosque(
        name: json['name'] as String? ?? 'مسجد',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        distanceMeters: (json['distanceMeters'] as num).toDouble(),
        address: json['address'] as String?,
      );
}

class MosquesResult {
  const MosquesResult({
    required this.mosques,
    required this.radiusMeters,
    this.isFallbackLocation = false,
    this.fromCache = false,
  });

  final List<Mosque> mosques;
  final int radiusMeters;
  final bool isFallbackLocation;
  final bool fromCache;
}
