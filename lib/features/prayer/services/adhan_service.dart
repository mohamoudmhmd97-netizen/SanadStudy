// lib/features/prayer/services/adhan_service.dart
import 'package:adhan/adhan.dart';

class DailyPrayerTimes {
  const DailyPrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  Map<String, DateTime> get fardPrayers => {
        'Fajr': fajr,
        'Dhuhr': dhuhr,
        'Asr': asr,
        'Maghrib': maghrib,
        'Isha': isha,
      };
}

class AdhanService {
  AdhanService._();
  static final AdhanService instance = AdhanService._();

  DailyPrayerTimes calculateForDate({
    required double latitude,
    required double longitude,
    DateTime? date,
    CalculationMethod method = CalculationMethod.egyptian,
    Madhab madhab = Madhab.shafi,
  }) {
    final coords = Coordinates(latitude, longitude);
    final params = method.getParameters()..madhab = madhab;
    final targetDate = DateComponents.from(date ?? DateTime.now());
    final times = PrayerTimes(coords, targetDate, params);

    return DailyPrayerTimes(
      fajr: times.fajr,
      sunrise: times.sunrise,
      dhuhr: times.dhuhr,
      asr: times.asr,
      maghrib: times.maghrib,
      isha: times.isha,
    );
  }

  double qiblaBearing({
    required double latitude,
    required double longitude,
  }) {
    return Qibla(Coordinates(latitude, longitude)).direction;
  }
}
