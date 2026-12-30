// lib/features/azkar/presentation/azkar_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sakina_app/app/theme/app_theme.dart';
import 'package:sakina_app/features/azkar/presentation/azkar_detail_screen.dart';


// ─── Models ──────────────────────────────────────
class AzkarCategory {
  final String id;
  final String title;
  final String icon;
  final Color color;
  final List<Zikr> azkar;

  AzkarCategory({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
    required this.azkar,
  });

  factory AzkarCategory.fromJson(Map<String, dynamic> j) => AzkarCategory(
        id: j['id'],
        title: j['title'],
        icon: j['icon'],
        color: Color(int.parse(j['color'].replaceAll('#', 'FF'), radix: 16)),
        azkar: (j['azkar'] as List).map((e) => Zikr.fromJson(e)).toList(),
      );
}

class Zikr {
  final int id;
  final String text;
  final String source;
  final int count;
  final String fadl;

  Zikr({
    required this.id,
    required this.text,
    required this.source,
    required this.count,
    required this.fadl,
  });

  factory Zikr.fromJson(Map<String, dynamic> j) => Zikr(
        id: j['id'],
        text: j['text'],
        source: j['source'],
        count: j['count'],
        fadl: j['fadl'],
      );
}

// ─── Screen ──────────────────────────────────────
class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});

  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> {
  List<AzkarCategory> _categories = [];
  bool _loading = true;
  bool _error   = false;

  @override
  void initState() {
    super.initState();
    _loadAzkar();
  }

  Future<void> _loadAzkar() async {
    try {
      final String data =
          await rootBundle.loadString('assets/data/azkar.json');
      final Map<String, dynamic> json = jsonDecode(data);
      final List cats = json['categories'];
      setState(() {
        _categories = cats.map((e) => AzkarCategory.fromJson(e)).toList();
        _loading = false;
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الأذكار: $e');
      setState(() { _loading = false; _error = true; });
    }
  }

  IconData _iconFor(String name) {
    switch (name) {
      case 'sunrise': return Icons.wb_sunny_outlined;
      case 'sunset':  return Icons.nights_stay_outlined;
      case 'moon':    return Icons.bedtime_outlined;
      case 'prayer':  return Icons.mosque_outlined;
      case 'wake':    return Icons.alarm_outlined;
      case 'shield':  return Icons.shield_outlined;
      default:        return Icons.auto_awesome_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text(
          'الأذكار اليومية',
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: AppColors.ivory,
        elevation: 0,
        centerTitle: true,
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                  color: AppColors.primaryGreen))
          : _error
              ? _buildError()
              : _buildGrid(),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.05,
      ),
      itemCount: _categories.length,
      itemBuilder: (ctx, i) {
        final cat = _categories[i];
        return _CategoryCard(
          category: cat,
          iconData: _iconFor(cat.icon),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AzkarDetailScreen(category: cat),
            ),
          ),
        );
      },
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_off_outlined,
                size: 56, color: AppColors.darkGrey.withOpacity(0.4)),
            const SizedBox(height: 16),
            const Text(
              'تأكد من إضافة الملف:\nassets/data/azkar.json',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                color: Color(0xFF6B6B6B),
                height: 1.8,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                setState(() { _loading = true; _error = false; });
                _loadAzkar();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة المحاولة',
                  style: TextStyle(fontFamily: 'Cairo')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Category Card ───────────────────────────────
class _CategoryCard extends StatelessWidget {
  final AzkarCategory category;
  final IconData iconData;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.category,
    required this.iconData,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color      = category.color;
    final lightColor = color.withOpacity(0.1);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.2), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // الأيقونة
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: lightColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(iconData, color: color, size: 24),
              ),
              const Spacer(),
              // اسم الفئة
              Text(
                category.title,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 4),
              // عدد الأذكار
              Text(
                '${category.azkar.length} ذكر',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}