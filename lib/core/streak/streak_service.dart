// lib/core/streak/streak_service.dart
//
// خدمة التتابع اليومي (الورد اليومي) — تسجّل قراءة المستخدم كل يوم
// وتحسب أيام التتابع الحالية والأطول، وتُستخدم لعرض شارة التحفيز
// ولإلغاء تنبيه "حافظ على تتابعك" عند القراءة فعليًا.

import 'package:sakina_app/core/database/database_helper.dart';
import 'package:sakina_app/core/notifications/notification_service.dart';

class StreakService {
  StreakService._();
  static final StreakService instance = StreakService._();

  String _today() => DateTime.now().toIso8601String().substring(0, 10);

  /// يُستدعى عند فتح آية/سورة أو تشغيل تلاوة — يسجل أن المستخدم قرأ اليوم.
  /// ضعها في quran_reading_screen.dart عند: تحديد آية، تشغيل صوت، فتح تفسير.
  Future<void> recordReadingToday({int ayahsRead = 1}) async {
    if (ayahsRead < 1) {
      throw ArgumentError.value(ayahsRead, 'ayahsRead', 'Must be positive.');
    }
    final db = await DatabaseHelper.instance.database;
    final today = _today();
    await db.transaction((txn) async {
      final rows = await txn.query(
        'quran_reading_streak',
        columns: ['ayahs_read'],
        where: 'date = ?',
        whereArgs: [today],
        limit: 1,
      );
      if (rows.isEmpty) {
        await txn.insert('quran_reading_streak', {
          'date': today,
          'ayahs_read': ayahsRead,
        });
      } else {
        final current = rows.first['ayahs_read'] as int? ?? 0;
        await txn.update(
          'quran_reading_streak',
          {'ayahs_read': current + ayahsRead},
          where: 'date = ?',
          whereArgs: [today],
        );
      }
    });

    // ألغِ تنبيه "حافظ على تتابعك" لهذا اليوم لأن المستخدم قرأ بالفعل
    await NotificationService.instance.cancelStreakWarningForToday();
  }

  /// يحسب عدد الأيام المتتالية حتى اليوم (أو حتى الأمس إن لم يقرأ اليوم بعد).
  Future<int> getCurrentStreak() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('quran_reading_streak', orderBy: 'date DESC');
    if (rows.isEmpty) return 0;

    final readDates = rows.map((r) => r['date'] as String).toSet();
    int streak = 0;
    var cursor = DateTime.now();

    // إن لم يقرأ اليوم بعد، ابدأ العدّ من الأمس حتى لا تنكسر السلسلة فورًا
    if (!readDates.contains(_today())) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    while (true) {
      final key = cursor.toIso8601String().substring(0, 10);
      if (readDates.contains(key)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  Future<int> getLongestStreak() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('quran_reading_streak', orderBy: 'date ASC');
    if (rows.isEmpty) return 0;

    final dates = rows.map((r) => DateTime.parse(r['date'] as String)).toList();
    int longest = 1, current = 1;
    for (var i = 1; i < dates.length; i++) {
      final diff = dates[i].difference(dates[i - 1]).inDays;
      if (diff == 1) {
        current++;
        longest = longest > current ? longest : current;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return longest;
  }

  Future<bool> hasReadToday() async {
    final db = await DatabaseHelper.instance.database;
    final rows =
        await db.query('quran_reading_streak', where: 'date = ?', whereArgs: [_today()]);
    return rows.isNotEmpty;
  }
}
