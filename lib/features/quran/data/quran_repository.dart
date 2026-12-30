// lib/features/quran/data/quran_repository.dart
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sakina_app/core/database/database_helper.dart';
import 'package:sakina_app/features/quran/data/models/quran_ayah_model.dart';
import 'package:sakina_app/features/quran/data/quran_content_service.dart';
import 'package:sakina_app/core/audio/audio_player_service.dart';
import 'package:sakina_app/core/audio/audio_url_helper.dart';

class QuranRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final QuranContentService _contentService = QuranContentService.instance;

  // 1️⃣ دالة لجلب كل الآيات الخاصة بسورة معينة
  Future<List<QuranAyah>> getAyahsBySurah(int surahNumber ) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'quran',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      orderBy: 'ayah_number ASC',
    );

    return List.generate(maps.length, (i) {
      return QuranAyah.fromMap(maps[i]);
    });
  }

  // جلب نص التجويد لسورة كاملة
  Future<Map<int, String>> getSurahTajweed(int surahNumber) async {
    return await _contentService.getTajweedText(surahNumber);
  }

  // جلب تفسير آية معينة
  Future<String?> getAyahTafsir(int surahNumber, int ayahNumber) async {
    return await _contentService.getTafsir(surahNumber, ayahNumber);
  }

  // 2️⃣ دالة لجلب قائمة السور المتاحة
  Future<List<Map<String, dynamic>>> getAllSurahs() async {
    final List<String> surahNames = [
      "الفاتحة", "البقرة", "آل عمران", "النساء", "المائدة", "الأنعام", "الأعراف", "الأنفال", "التوبة",
      "يونس", "هود", "يوسف", "الرعد", "إبراهيم", "الحجر", "النحل", "الإسراء", "الكهف", "مريم", "طه",
      "الأنبياء", "الحج", "المؤمنون", "النور", "الفرقان", "الشعراء", "النمل", "القصص", "العنكبوت",
      "الروم", "لقمان", "السجدة", "الأحزاب", "سبأ", "فاطر", "يس", "الصافات", "ص", "الزمر", "غافر",
      "فصلت", "الشورى", "الزخرف", "الدخان", "الجاثية", "الأحقاف", "محمد", "الفتح", "الحجرات", "ق",
      "الذاريات", "الطور", "النجم", "القمر", "الرحمن", "الواقعة", "الحديد", "المجادلة", "الحشر",
      "الممتحنة", "الصف", "الجمعة", "المنافقون", "التغابن", "الطلاق", "التحريم", "الملك", "القلم",
      "الحاقة", "المعارج", "نوح", "الجن", "المزمل", "المدثر", "القيامة", "الإنسان", "المرسلات",
      "النبأ", "النازعات", "عبس", "التكوير", "الانفطار", "المطففين", "الانشقاق", "البروج", "الطارق",
      "الأعلى", "الغاشية", "الفجر", "البلد", "الشمس", "الليل", "الضحى", "الشرح", "التين", "العلق",
      "القدر", "البينة", "الزلزلة", "العاديات", "القارعة", "التكاثر", "العصر", "الهمزة", "الفيل",
      "قريش", "الماعون", "الكوثر", "الكافرون", "النصر", "المسد", "الإخلاص", "الفلق", "الناس"
    ];

    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> result = await db.rawQuery(
          'SELECT DISTINCT surah_number FROM quran ORDER BY surah_number ASC'
      );
      
      if (result.isNotEmpty) {
        return List.generate(result.length, (index) {
          int sNum = result[index]['surah_number'] as int;
          return {
            'surah_number': sNum,
            'surah_name': surahNames[sNum - 1]
          };
        });
      }
    } catch (e) {
      print("Database read error, using offline backup: $e");
    }

    return List.generate(114, (index) => {
      'surah_number': index + 1,
      'surah_name': surahNames[index]
    });
  }

  // 3️⃣ دالة للبحث داخل القرآن
  Future<List<QuranAyah>> searchQuran(String query) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'quran',
      where: 'text LIKE ?',
      whereArgs: ['%$query%'],
    );

    return List.generate(maps.length, (i) {
      return QuranAyah.fromMap(maps[i]);
    });
  }

  // 4️⃣ ميزة الصوتيات
  String getOnlineAudioUrl(int surahNumber) {
    return AudioUrlHelper.onlineAudioUrl(
      reciterKey: AudioPlayerService.instance.reciterKey,
      surahNumber: surahNumber,
    );
  }

  Future<String> getLocalAudioPath(int surahNumber ) async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/surah_$surahNumber.mp3';
  }

  Future<bool> isSurahDownloaded(int surahNumber) async {
    final path = await getLocalAudioPath(surahNumber);
    return File(path).existsSync();
  }

  Future<bool> downloadSurah(int surahNumber, Function(double) onProgress) async {
    try {
      final url = getOnlineAudioUrl(surahNumber);
      final localPath = await getLocalAudioPath(surahNumber);
      
      final client = http.Client( );
      final request = http.Request('GET', Uri.parse(url ));
      final response = await client.send(request);
      
      final contentLength = response.contentLength ?? 1;
      List<int> bytes = [];
      
      await response.stream.listen((List<int> newBytes) {
        bytes.addAll(newBytes);
        final progress = bytes.length / contentLength;
        onProgress(progress);
      }).asFuture();
      
      final file = File(localPath);
      await file.writeAsBytes(bytes);
      return true;
    } catch (e) {
      print("خطأ أثناء تحميل السورة: $e");
      return false;
    }
  }

  Future<void> deleteDownloadedSurah(int surahNumber) async {
    final path = await getLocalAudioPath(surahNumber);
    final file = File(path);
    if (file.existsSync()) {
      await file.delete();
    }
  }
}
