// lib/features/quran/data/quran_content_service.dart
//
// خدمة مسؤولة عن جلب نص التجويد الملوّن والتفسير من alquran.cloud،
// وتخزينهما محليًا في SQLite حتى يعمل التطبيق بلا إنترنت بعد أول تحميل.
//
// يتم إنشاء جداول التخزين المؤقت عبر ترحيل قاعدة البيانات في DatabaseHelper.

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:sakina_app/core/database/database_helper.dart';

class QuranContentService {
  QuranContentService._();
  static final QuranContentService instance = QuranContentService._();

  static const _tajweedBase = 'https://api.alquran.cloud/v1/surah';
  static const _ayahBase = 'https://api.alquran.cloud/v1/ayah';

  // التفسير الميسّر: تفسير موجز ومباشر مناسب لعموم المستخدمين.
  // يمكن لاحقًا إضافة نسخ أخرى مثل ar.jalalayn أو ar.qurtubi بنفس الطريقة.
  static const tafsirEditions = {
    'ar.muyassar': 'التفسير الميسر',
  };

  /// يعيد خريطة (رقم الآية -> نص موسوم بالتجويد) لسورة كاملة.
  /// يقرأ من القاعدة المحلية أولًا، وإن لم توجد يجلبها من الشبكة ويخزنها.
  Future<Map<int, String>> getTajweedText(int surahNumber) async {
    try {
      if (surahNumber < 1 || surahNumber > 114) return {};
      final db = await DatabaseHelper.instance.database;
      final cached = await db.query(
        'quran_tajweed',
        where: 'surah_number = ?',
        whereArgs: [surahNumber],
      );
      if (cached.isNotEmpty) {
        return {
          for (final row in cached)
            row['ayah_number'] as int: row['tajweed_text'] as String,
        };
      }

      final res = await http
          .get(Uri.parse('$_tajweedBase/$surahNumber/quran-tajweed'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return {};

      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final ayahs = data['data']['ayahs'] as List;

      final result = <int, String>{};
      final batch = db.batch();
      for (final a in ayahs) {
        final num = a['numberInSurah'] as int;
        final text = a['text'] as String;
        result[num] = text;
        batch.insert(
          'quran_tajweed',
          {
            'surah_number': surahNumber,
            'ayah_number': num,
            'tajweed_text': text,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
      return result;
    } catch (_) {
      // لا اتصال أو خطأ من الخادم — نرجع خريطة فارغة والشاشة تتراجع
      // تلقائيًا لعرض النص العادي بدون تلوين.
      return {};
    }
  }

  /// يعيد نص التفسير لآية واحدة، مع تخزين محلي.
  Future<String?> getTafsir(
    int surahNumber,
    int ayahNumber, {
    String edition = 'ar.muyassar',
  }) async {
    try {
      if (surahNumber < 1 || surahNumber > 114 || ayahNumber < 1) return null;
      final db = await DatabaseHelper.instance.database;
      final cached = await db.query(
        'quran_tafsir',
        where: 'surah_number = ? AND ayah_number = ? AND edition = ?',
        whereArgs: [surahNumber, ayahNumber, edition],
      );
      if (cached.isNotEmpty) return cached.first['tafsir_text'] as String;

      final res = await http
          .get(Uri.parse('$_ayahBase/$surahNumber:$ayahNumber/$edition'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final text = (data['data']['text'] as String).trim();

      await db.insert(
        'quran_tafsir',
        {
          'surah_number': surahNumber,
          'ayah_number': ayahNumber,
          'edition': edition,
          'tafsir_text': text,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return text;
    } catch (_) {
      return null;
    }
  }
}
