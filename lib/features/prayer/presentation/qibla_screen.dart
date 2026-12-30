// lib/features/prayer/presentation/qibla_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:sakina_app/app/theme/app_colors.dart';
import 'package:sakina_app/core/location/location_service.dart';
import 'package:sakina_app/features/prayer/services/adhan_service.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  double? _qiblaDirection;
  bool _isFallback = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadQibla();
  }

  Future<void> _loadQibla() async {
    final loc = await LocationService.instance.getCurrentOrCachedLocation();
    final bearing = AdhanService.instance.qiblaBearing(
      latitude: loc.latitude,
      longitude: loc.longitude,
    );
    if (!mounted) return;
    setState(() {
      _qiblaDirection = bearing;
      _isFallback = loc.isFallback;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<CompassEvent>(
              stream: FlutterCompass.events,
              builder: (context, snapshot) {
                final heading = snapshot.data?.heading;
                final qibla = _qiblaDirection ?? 136.0;
                final diff = heading == null ? qibla : (qibla - heading);
                final angleRad = diff * (math.pi / 180);

                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 260,
                          height: 260,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).cardColor,
                            border: Border.all(
                              color: AppColors.emerald,
                              width: 4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.emerald.withOpacity(0.15),
                                blurRadius: 24,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: Transform.rotate(
                            angle: angleRad,
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.navigation,
                                  size: 84,
                                  color: AppColors.emerald,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'الكعبة',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'زاوية القبلة: ${qibla.toStringAsFixed(1)}°',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          heading == null
                              ? 'حساس البوصلة غير متوفر على هذا الجهاز.'
                              : 'حرّك الهاتف على سطح مستوٍ حتى يشير السهم للأعلى.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                        if (_isFallback) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'تم استخدام الموقع الافتراضي (القاهرة). فعّل GPS لدقة أعلى.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.gold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
