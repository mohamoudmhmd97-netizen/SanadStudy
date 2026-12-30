// lib/app/theme/app_colors.dart
import 'package:flutter/material.dart';

/// مصدر موحد لكل ألوان تطبيق سكينة (Light & Dark + Luxury Emerald/Gold).
class AppColors {
  AppColors._();

  // — العلامة التجارية —
  static const Color primaryGreen = Color(0xFF1D9E75);
  static const Color emerald = Color(0xFF1D9E75);
  static const Color emeraldDeep = Color(0xFF0B4F3E);
  static const Color emeraldDark = Color(0xFF0F6E56);
  static const Color emeraldLight = Color(0xFFE1F5EE);
  static const Color emeraldGlow = Color(0xFF2CC295);

  // — ذهبي فاخر —
  static const Color golden = Color(0xFFD4AF37);
  static const Color gold = Color(0xFFC9962B);
  static const Color goldLight = Color(0xFFFBF2DC);

  // — خلفيات Light —
  static const Color ivory = Color(0xFFFDFBF7);
  static const Color bg = Color(0xFFF4F7F5);

  // — خلفيات Dark (Obsidian Emerald) —
  static const Color darkBg = Color(0xFF0E1412);
  static const Color cardDark = Color(0xFF161F1C);
  static const Color elevatedDark = Color(0xFF1E2925);

  // — النصوص —
  static const Color textPrimary = Color(0xFF13201B);
  static const Color textMuted = Color(0xFF63706B);
  static const Color darkGrey = Color(0xFF2C3500);

  // — فواصل وحالات —
  static const Color divider = Color(0xFFE3EAE7);
  static const Color dividerDark = Color(0xFF26332E);
  static const Color danger = Color(0xFFC0392B);
  static const Color success = Color(0xFF1D9E75);

  // — تدرجات الهوية —
  static const LinearGradient heroGradient = LinearGradient(
    colors: [emeraldDeep, emeraldDark, emerald],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFB8860B), golden],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );
}
