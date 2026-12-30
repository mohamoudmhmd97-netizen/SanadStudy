
import 'package:flutter/material.dart';
import 'package:sakina_app/core/database/database_helper.dart';
import 'package:sakina_app/core/audio/audio_player_service.dart'; // ✅ مسار صحيح
import 'package:sakina_app/app/theme/app_theme.dart';
import 'package:sakina_app/features/quran/presentation/quran_reading_screen.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List<Map<String, dynamic>> _bookmarks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final bms = await DatabaseHelper.instance.getBookmarks();
    setState(() {
      _bookmarks = bms;
      _loading   = false;
    });
  }

  Future<void> _delete(int surahNumber, int ayahNumber) async {
    await DatabaseHelper.instance.removeBookmark(surahNumber, ayahNumber);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تمت الإزالة', style: TextStyle(fontFamily: 'Cairo')),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  /// ✅ إصلاح: تحويل بيانات الـ bookmark إلى بنية ayah صحيحة
  Map<String, dynamic> _toAyahMap(Map<String, dynamic> bm) {
    return {
      'ayah_number': bm['ayah_number'],
      'text':        bm['ayah_text'] ?? '',
      'surah_number': bm['surah_number'],
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('المرجعيات المحفوظة',
            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.8),
          child: Container(height: 0.8, color: AppColors.divider),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.emerald))
          : _bookmarks.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.emerald,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _bookmarks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final bm          = _bookmarks[i];
                      final surahNumber = bm['surah_number'] as int;
                      final ayahNumber  = bm['ayah_number']  as int;
                      final surahName   = bm['surah_name']   as String? ?? '';
                      final ayahText    = bm['ayah_text']    as String? ?? '';

                      return Dismissible(
                        key: Key('bm_${surahNumber}_$ayahNumber'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.delete_outline,
                              color: Colors.white),
                        ),
                        onDismissed: (_) => _delete(surahNumber, ayahNumber),
                        child: GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuranReadingScreen(
                                surahNumber: surahNumber,
                                surahName:   surahName,
                              ),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // رأس البطاقة
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    // أزرار الإجراءات
                                    Row(
                                      children: [
                                        // ✅ زر التشغيل بالبنية الصحيحة
                                        GestureDetector(
                                          onTap: () {
                                            AudioPlayerService.instance.playAyah(
                                              surah:    surahNumber,
                                              ayah:     ayahNumber,
                                              allAyahs: [_toAyahMap(bm)],
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            margin: const EdgeInsets.only(right: 8),
                                            decoration: BoxDecoration(
                                              color: AppColors.emerald.withOpacity(0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                                Icons.play_arrow_rounded,
                                                size: 20,
                                                color: AppColors.emerald),
                                          ),
                                        ),
                                        // زر الحذف
                                        GestureDetector(
                                          onTap: () =>
                                              _delete(surahNumber, ayahNumber),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: Colors.redAccent
                                                  .withOpacity(0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                                Icons.bookmark_remove_outlined,
                                                size: 16,
                                                color: Colors.redAccent),
                                          ),
                                        ),
                                      ],
                                    ),
                                    // اسم السورة + رقم الآية
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppColors.emeraldLight,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            'آية $ayahNumber',
                                            style: const TextStyle(
                                                fontFamily: 'Cairo',
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.emeraldDark),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'سورة $surahName',
                                          style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.bookmark_rounded,
                                            color: AppColors.gold, size: 16),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                // نص الآية
                                Text(
                                  ayahText.length > 120
                                      ? '${ayahText.substring(0, 120)}...'
                                      : ayahText,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 16,
                                      height: 1.8,
                                      color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 8),
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text('اضغط للانتقال للسورة',
                                        style: TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 11,
                                            color: AppColors.textMuted)),
                                    SizedBox(width: 4),
                                    Icon(Icons.arrow_back_ios_rounded,
                                        size: 11, color: AppColors.textMuted),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bookmark_border_rounded,
              size: 72, color: AppColors.emerald.withOpacity(0.3)),
          const SizedBox(height: 16),
          const Text(
            'لا توجد مرجعيات بعد',
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            'افتح أي سورة واضغط على آية\nلحفظها هنا',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Cairo', fontSize: 14, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
