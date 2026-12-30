// lib/features/mosques/presentation/mosques_screen.dart
import 'package:flutter/material.dart';
import 'package:sakina_app/app/theme/app_colors.dart';
import 'package:sakina_app/features/mosques/data/mosque_model.dart';
import 'package:sakina_app/features/mosques/services/mosques_service.dart';

class MosquesScreen extends StatefulWidget {
  const MosquesScreen({super.key});

  @override
  State<MosquesScreen> createState() => _MosquesScreenState();
}

class _MosquesScreenState extends State<MosquesScreen> {
  static const _radiusOptions = [1000, 3000, 5000];
  int _selectedRadius = 3000;
  late Future<MosquesResult> _future;

  @override
  void initState() {
    super.initState();
    _future = MosquesService.instance.fetchNearbyMosques(
      radiusMeters: _selectedRadius,
    );
  }

  void _reload({int? radiusMeters}) {
    setState(() {
      if (radiusMeters != null) _selectedRadius = radiusMeters;
      _future = MosquesService.instance.fetchNearbyMosques(
        radiusMeters: _selectedRadius,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المساجد القريبة'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: _radiusOptions.map((r) {
                final km = r ~/ 1000;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text('$km كم'),
                    selected: _selectedRadius == r,
                    onSelected: (_) => _reload(radiusMeters: r),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: FutureBuilder<MosquesResult>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off,
                            size: 48,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'تعذر جلب المساجد القريبة حالياً. تأكد من الإنترنت وتفعيل الموقع ثم حاول مرة أخرى.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _reload,
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final result = snapshot.data!;
                final mosques = result.mosques;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (result.isFallbackLocation)
                      _BannerNotice(
                        icon: Icons.location_off,
                        color: AppColors.gold,
                        text:
                            'الموقع غير مفعّل — النتائج المعروضة لمنطقة القاهرة الافتراضية. فعّل GPS لنتائج حولك.',
                      ),
                    if (result.fromCache)
                      _BannerNotice(
                        icon: Icons.offline_pin_outlined,
                        color: AppColors.emeraldDark,
                        text:
                            'تعذر الاتصال بالإنترنت — تم عرض آخر قائمة مساجد محفوظة على جهازك.',
                      ),
                    if (mosques.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: Text('لم يتم العثور على مساجد ضمن هذا النطاق.'),
                        ),
                      )
                    else
                      ...mosques.map(
                        (mosque) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: AppColors.emeraldLight,
                                child: Icon(
                                  Icons.mosque,
                                  color: AppColors.emerald,
                                ),
                              ),
                              title: Text(
                                mosque.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                mosque.address == null || mosque.address!.isEmpty
                                    ? 'مسافة هوائية تقريبية: ${mosque.formattedDistance}'
                                    : '${mosque.address} • ${mosque.formattedDistance}',
                              ),
                              trailing: IconButton(
                                tooltip: 'فتح الاتجاهات في الخرائط',
                                icon: const Icon(
                                  Icons.directions,
                                  color: AppColors.emerald,
                                ),
                                onPressed: () =>
                                    MosquesService.instance.openInMaps(mosque),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerNotice extends StatelessWidget {
  const _BannerNotice({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 12.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
