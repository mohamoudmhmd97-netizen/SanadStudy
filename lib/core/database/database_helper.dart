// lib/core/database/database_helper.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static bool _ffiInitialized = false;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sakina.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final isFfiDesktop = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux);

    late final String path;
    if (isFfiDesktop) {
      if (!_ffiInitialized) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
        _ffiInitialized = true;
      }
      final directory = await getApplicationSupportDirectory();
      await directory.create(recursive: true);
      path = join(directory.path, filePath);
    } else {
      path = join(await getDatabasesPath(), filePath);
    }

    return openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
      onOpen: (db) {
        // نشغّل الملء في الخلفية دون انتظار لتجنب تجميد الـ UI
        _fillInBackground(db);
      },
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quran (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        surah_number INTEGER NOT NULL,
        ayah_number  INTEGER NOT NULL,
        text         TEXT    NOT NULL,
        translation  TEXT    DEFAULT ''
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_surah ON quran (surah_number)');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS azkar (
        id      INTEGER PRIMARY KEY AUTOINCREMENT,
        title   TEXT,
        content TEXT,
        count   INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookmarks (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        surah_number INTEGER NOT NULL,
        ayah_number  INTEGER NOT NULL,
        surah_name   TEXT,
        ayah_text    TEXT,
        created_at   TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS reading_progress (
        id            INTEGER PRIMARY KEY,
        surah_number  INTEGER,
        ayah_number   INTEGER,
        updated_at    TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    await _createV2Tables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createV2Tables(db);
    }
  }

  Future<void> _createV2Tables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quran_tajweed (
        surah_number INTEGER NOT NULL CHECK (surah_number BETWEEN 1 AND 114),
        ayah_number INTEGER NOT NULL CHECK (ayah_number > 0),
        tajweed_text TEXT NOT NULL,
        PRIMARY KEY (surah_number, ayah_number)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quran_tafsir (
        surah_number INTEGER NOT NULL CHECK (surah_number BETWEEN 1 AND 114),
        ayah_number INTEGER NOT NULL CHECK (ayah_number > 0),
        edition TEXT NOT NULL,
        tafsir_text TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        PRIMARY KEY (surah_number, ayah_number, edition)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_quran_tafsir_edition
      ON quran_tafsir (edition)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quran_reading_streak (
        date TEXT PRIMARY KEY NOT NULL,
        ayahs_read INTEGER NOT NULL DEFAULT 0 CHECK (ayahs_read >= 0)
      )
    ''');
  }

  // ─── خلفية آمنة للملء ───────────────────────────────────────────────────────
  void _fillInBackground(Database db) {
    // نشغّل في compute() لتجنب تجميد الـ main thread
    Future.microtask(() async {
      try {
        final countResult = await db.rawQuery('SELECT COUNT(*) as c FROM quran');
        final count = countResult.first['c'] as int? ?? 0;
        if (count > 0) return; // البيانات موجودة بالفعل

        debugPrint('⚙️ قاعدة البيانات فارغة — بدء تحميل المصحف...');

        final response = await http.get(
          Uri.parse('https://api.alquran.cloud/v1/quran/quran-simple'),
        ).timeout(const Duration(seconds: 60));

        if (response.statusCode != 200) {
          debugPrint('❌ فشل جلب المصحف: ${response.statusCode}');
          return;
        }

        // معالجة JSON في isolate منفصل
        final surahs = await compute(_parseQuranJson, response.body);

        // إدخال بالـ Batch لأقصى سرعة
        final batch = db.batch();
        for (final ayah in surahs) {
          batch.insert('quran', ayah,
              conflictAlgorithm: ConflictAlgorithm.ignore);
        }
        await batch.commit(noResult: true);
        debugPrint('✅ تم تحميل المصحف الشريف — ${surahs.length} آية');
      } catch (e) {
        debugPrint('❌ خطأ في تحميل المصحف: $e');
      }
    });
  }

  // ─── Bookmark helpers ───────────────────────────────────────────────────────
  Future<void> addBookmark({
    required int surahNumber,
    required int ayahNumber,
    required String surahName,
    required String ayahText,
  }) async {
    final db = await database;
    await db.insert(
      'bookmarks',
      {
        'surah_number': surahNumber,
        'ayah_number':  ayahNumber,
        'surah_name':   surahName,
        'ayah_text':    ayahText,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeBookmark(int surahNumber, int ayahNumber) async {
    final db = await database;
    await db.delete(
      'bookmarks',
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
    );
  }

  Future<List<Map<String, dynamic>>> getBookmarks() async {
    final db = await database;
    return db.query('bookmarks', orderBy: 'created_at DESC');
  }

  Future<bool> isBookmarked(int surahNumber, int ayahNumber) async {
    final db  = await database;
    final res = await db.query(
      'bookmarks',
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
    );
    return res.isNotEmpty;
  }

  // ─── Reading progress ───────────────────────────────────────────────────────
  Future<void> saveReadingProgress(int surahNumber, int ayahNumber) async {
    final db = await database;
    await db.insert(
      'reading_progress',
      {
        'id':           1,
        'surah_number': surahNumber,
        'ayah_number':  ayahNumber,
        'updated_at':   DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getReadingProgress() async {
    final db  = await database;
    final res = await db.query('reading_progress', where: 'id = 1');
    return res.isNotEmpty ? res.first : null;
  }
}

// دالة في isolate منفصل لمعالجة JSON الضخم
List<Map<String, dynamic>> _parseQuranJson(String body) {
  final data   = json.decode(body) as Map<String, dynamic>;
  final surahs = data['data']['surahs'] as List;
  final result = <Map<String, dynamic>>[];

  for (final surah in surahs) {
    final surahNumber = surah['number'] as int;
    final ayahs       = surah['ayahs'] as List;
    for (final ayah in ayahs) {
      result.add({
        'surah_number': surahNumber,
        'ayah_number':  ayah['numberInSurah'] as int,
        'text':         ayah['text'] as String,
        'translation':  '',
      });
    }
  }
  return result;
}
