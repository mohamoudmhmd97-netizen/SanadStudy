// lib/app/theme/theme_service.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina_app/app/theme/app_theme.dart';

class ThemeService extends ChangeNotifier {
  static final ThemeService instance = ThemeService._();
  ThemeService._() {
    _loadTheme();
  }

  bool _isDarkMode = false;
  bool _followSystemTheme = true;

  bool      get isDarkMode => _isDarkMode;
  ThemeMode get themeMode =>
      _followSystemTheme ? ThemeMode.system : (_isDarkMode ? ThemeMode.dark : ThemeMode.light);

  // ✅ يفوّض لـ AppTheme — لا تكرار
  ThemeData get lightTheme => AppTheme.light;
  ThemeData get darkTheme  => AppTheme.dark;

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('dark_mode_enabled') ?? false;
    _followSystemTheme = prefs.getBool('follow_system_theme') ?? true;
    notifyListeners();
  }

  Future<void> toggleTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = value;
    _followSystemTheme = false;
    await prefs.setBool('dark_mode_enabled', value);
    await prefs.setBool('follow_system_theme', false);
    notifyListeners();
  }

  Future<void> setSystemTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _followSystemTheme = true;
    await prefs.setBool('follow_system_theme', true);
    notifyListeners();
  }
}
