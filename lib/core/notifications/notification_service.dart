// lib/core/notifications/notification_service.dart
import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  // 1. المشغل الخاص (Private Constructor)
  NotificationService._();
  
  // 2. النسخة الوحيدة (Singleton Instance)
  static final NotificationService instance = NotificationService._();

  // 3. المشغل العام (لحل خطأ الاستدعاء في main.dart)
  factory NotificationService() => instance;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // معرّفات الإشعارات الثابتة
  static const _idDailyReminder = 1001;
  static const _idStreakWarning = 1002;
  static const _idPrayerBase = 2000; // + index لكل صلاة (0..4)

  static const _prayerKeys = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  static const _prayerLabelsAr = {
    'Fajr': 'الفجر',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  // 4. دالة التهيئة الأساسية
  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.createNotificationChannel(const AndroidNotificationChannel(
        'skeenah_daily',
        'تذكيرات سكينة',
        description: 'تذكيرات الورد اليومي ومواقيت الصلاة',
        importance: Importance.high,
      ));
    } else if (Platform.isIOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }

    _initialized = true;
  }

  // دالة التهيئة باسم إضافي لضمان التوافق مع main.dart
  Future<void> initNotification() async {
    await init();
  }

  /// إظهار إشعار فوري
  Future<void> showNotification({
    int id = 0,
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();
    const androidDetails = AndroidNotificationDetails(
      'skeenah_daily', 'تذكيرات سكينة',
      importance: Importance.high, priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(id, title, body, notificationDetails, payload: payload);
  }

  // ─────────────────────── تذكير الورد اليومي ───────────────────────

  Future<void> scheduleDailyReminder({required int hour, required int minute}) async {
    await init();
    await _plugin.zonedSchedule(
      _idDailyReminder,
      'وقت وردك اليومي 📖',
      'خصص بضع دقائق لقراءة القرآن اليوم',
      _nextInstanceOfTime(hour, minute),
      const NotificationDetails(
        android: AndroidNotificationDetails('skeenah_daily', 'تذكيرات سكينة', importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_daily_enabled', true);
    await prefs.setInt('notif_daily_hour', hour);
    await prefs.setInt('notif_daily_minute', minute);
  }

  Future<void> cancelDailyReminder() async {
    await _plugin.cancel(_idDailyReminder);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_daily_enabled', false);
  }

  // ─────────────────────── تنبيه الحفاظ على التتابع ───────────────────────

  Future<void> scheduleStreakWarning({int hour = 21, int minute = 0}) async {
    await init();
    await _plugin.zonedSchedule(
      _idStreakWarning,
      'حافظ على تتابعك 🔥',
      'لم تقرأ اليوم بعد — لا تفقد سلسلة أيامك المتتالية',
      _nextInstanceOfTime(hour, minute),
      const NotificationDetails(
        android: AndroidNotificationDetails('skeenah_daily', 'تذكيرات سكينة', importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_streak_enabled', true);
  }

  Future<void> cancelStreakWarning() async {
    await _plugin.cancel(_idStreakWarning);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_streak_enabled', false);
  }

  Future<void> cancelStreakWarningForToday() async {
    await _plugin.cancel(_idStreakWarning);
  }

  // ─────────────────────── إشعارات مواقيت الصلاة ───────────────────────

  Future<void> schedulePrayerNotifications(Map<String, String> timings) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);

    for (var i = 0; i < _prayerKeys.length; i++) {
      final key = _prayerKeys[i];
      final label = _prayerLabelsAr[key] ?? key;
      final raw = timings[key] ?? timings[label];
      if (raw == null || raw.isEmpty) continue;
      final parts = raw.split(':');
      if (parts.length < 2) continue;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1].split(' ').first);
      if (hour == null || minute == null) continue;

      final when = _nextInstanceOfTime(hour, minute);
      if (when.isBefore(now)) continue;

      await _plugin.zonedSchedule(
        _idPrayerBase + i,
        'حان وقت صلاة $label',
        'حي على الصلاة، حي على الفلاح',
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails('skeenah_daily', 'تذكيرات سكينة', importance: Importance.high, priority: Priority.high),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_prayers_enabled', true);
    await prefs.setString('notif_prayers_last_scheduled_date', DateTime.now().toIso8601String().substring(0, 10));
  }

  Future<void> cancelPrayerNotifications() async {
    for (var i = 0; i < _prayerKeys.length; i++) {
      await _plugin.cancel(_idPrayerBase + i);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_prayers_enabled', false);
  }

  Future<bool> prayerNotificationsNeedRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString('notif_prayers_last_scheduled_date');
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return last != today;
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
