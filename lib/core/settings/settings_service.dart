import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _key = 'notifications_enabled';

  // حفظ حالة الإشعار
  static Future<void> setNotificationsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }

  // قراءة حالة الإشعار (القيمة الافتراضية true يعني مفعل)
  static Future<bool> isNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? true; 
  }
}