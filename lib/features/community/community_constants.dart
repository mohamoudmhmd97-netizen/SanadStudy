// lib/features/community/community_constants.dart
import 'package:flutter/material.dart';
import 'package:sakina_app/app/theme/app_colors.dart';
import 'package:sakina_app/app/widgets/sakina_transitions.dart';

class CC {
  CC._();

  // — موحدة مع الهوية الرسمية لتطبيق سكينة —
  static const emerald = AppColors.emerald;
  static const emeraldDark = AppColors.emeraldDark;
  static const emeraldLight = AppColors.emeraldLight;
  static const gold = AppColors.gold;
  static const goldLight = AppColors.goldLight;
  static const bg = AppColors.bg;
  static const white = Colors.white;
  static const textPrimary = AppColors.textPrimary;
  static const textMuted = AppColors.textMuted;
  static const divider = AppColors.divider;
  static const red = Color(0xFFDC2626);
  static const orange = Color(0xFFF59E0B);

  static const List<String> quickEmojis = [
    '📖', '🤲', '⚖️', '🕌', '💬', '🌙', '☀️', '🌿', '💚', '🕋', '📿', '✨',
  ];
  static const List<String> categories = ['قرآن', 'أذكار', 'فقه', 'سيرة', 'عام'];

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color surfaceOf(BuildContext context) =>
      isDark(context) ? AppColors.cardDark : Colors.white;

  static Color bgOf(BuildContext context) =>
      isDark(context) ? AppColors.darkBg : AppColors.bg;

  static Color textPrimaryOf(BuildContext context) =>
      isDark(context) ? Colors.white : AppColors.textPrimary;

  static Color borderOf(BuildContext context) =>
      isDark(context) ? AppColors.dividerDark : AppColors.divider;

  static Future<T?> push<T>(BuildContext context, Widget page) =>
      Navigator.of(context).push<T>(SakinaPageRoute(builder: (_) => page));

  static String categoryEmoji(String cat) => switch (cat) {
        'قرآن' => '📖',
        'أذكار' => '🤲',
        'فقه' => '⚖️',
        'سيرة' => '🕌',
        _ => '💬',
      };

  static Color nameColor(String name) {
    const cols = [
      emerald,
      gold,
      Color(0xFF7C3AED),
      emeraldDark,
      Color(0xFFDB2777),
    ];
    return cols[name.hashCode.abs() % cols.length];
  }

  static Widget dragHandle() => Center(
        child: Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: divider,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );

  static InputDecoration field(String label, IconData icon) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontFamily: 'Cairo', color: textMuted),
        prefixIcon: Icon(icon, color: emerald, size: 20),
        filled: true,
        fillColor: bg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: emerald, width: 1.5),
        ),
      );
}
