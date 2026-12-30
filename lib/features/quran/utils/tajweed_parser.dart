// lib/features/quran/utils/tajweed_parser.dart
//
// يحوّل نص الآية الموسوم بقواعد التجويد (الصادر من alquran.cloud
// edition: quran-tajweed) إلى قائمة InlineSpan ملونة حسب كل قاعدة.
//
// لماذا هذا الأسلوب وليس اكتشاف قواعد التجويد برمجيًا من نص عادي؟
// لأن استنتاج قواعد التجويد (إخفاء/إدغام/مدّ/قلقلة...) من الحروف يتطلب
// محرك صرفي/صوتي معقد وقابل للخطأ، وهذا خطر في محتوى قرآني.
// الأفضل الاعتماد على مصدر بيانات موسوم مسبقًا من جهة موثوقة، وهذا ما
// تفعله alquran.cloud عبر نسخة "quran-tajweed".

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class TajweedRule {
  final String key;
  final String labelAr;
  final Color color;
  const TajweedRule(this.key, this.labelAr, this.color);
}

class TajweedParser {
  // خريطة القواعد وألوانها (نفس الاصطلاح المستخدم في أغلب تطبيقات
  // المصحف الملون: كل قاعدة لها لون ثابت لتعويد العين عليه).
  static const List<TajweedRule> rules = [
    TajweedRule('ham_wasl', 'همزة الوصل', Color(0xFF9E9E9E)),
    TajweedRule('madda_normal', 'مد طبيعي', Color(0xFFA0522D)),
    TajweedRule('madda_permissible', 'مد جائز منفصل', Color(0xFF9400A8)),
    TajweedRule('madda_necessary', 'مد لازم', Color(0xFFC80000)),
    TajweedRule('madda_obligatory', 'مد واجب متصل', Color(0xFFC80000)),
    TajweedRule('qalqalah', 'قلقلة', Color(0xFFDD8B02)),
    TajweedRule('laam_shamsiyah', 'لام شمسية', Color(0xFF999999)),
    TajweedRule('ikhafa_shafawi', 'إخفاء شفوي', Color(0xFF00AAAA)),
    TajweedRule('iqlab', 'إقلاب', Color(0xFF26BFFD)),
    TajweedRule('idgham_shafawi', 'إدغام شفوي', Color(0xFFD500B7)),
    TajweedRule('ikhafa', 'إخفاء', Color(0xFF9400A8)),
    TajweedRule('idgham_ghunnah', 'إدغام بغنة', Color(0xFF169777)),
    TajweedRule('idgham_wo_ghunnah', 'إدغام بلا غنة', Color(0xFF169777)),
    TajweedRule('idgham_mutajanisayn', 'إدغام متجانسين', Color(0xFF169777)),
    TajweedRule('idgham_mutaqaribayn', 'إدغام متقاربين', Color(0xFF169777)),
    TajweedRule('ghunnah', 'غنة', Color(0xFFFF7E1E)),
    TajweedRule('slnt', 'حرف صامت (لا يُنطق)', Color(0xFFB0B0B0)),
  ];

  static final Map<String, TajweedRule> _byKey = {
    for (final r in rules) r.key: r,
  };

  static final RegExp _tagRegex =
      RegExp(r'<tajweed class="([a-zA-Z_]+)">(.*?)</tajweed>', dotAll: true);

  /// [raw] النص كما يعود من الـ API، مثال:
  /// "<tajweed class="ham_wasl">ا</tajweed>لْحَمْدُ للهِ"
  static List<InlineSpan> parse(
    String raw, {
    required double fontSize,
    required Color baseColor,
    required String fontFamily,
    Color? backgroundColor,
    void Function(String ruleKey, String ruleLabel)? onRuleTap,
  }) {
    final spans = <InlineSpan>[];
    int cursor = 0;

    for (final match in _tagRegex.allMatches(raw)) {
      if (match.start > cursor) {
        spans.add(_plain(
          raw.substring(cursor, match.start),
          fontSize, baseColor, fontFamily, backgroundColor,
        ));
      }
      final ruleKey = match.group(1)!;
      final text = match.group(2)!;
      final rule = _byKey[ruleKey];
      final color = rule?.color ?? baseColor;

      spans.add(TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSize,
          height: 2.4,
          color: color,
          backgroundColor: backgroundColor,
          fontWeight: rule != null ? FontWeight.w700 : FontWeight.normal,
        ),
        recognizer: (onRuleTap != null && rule != null)
            ? (TapGestureRecognizer()
              ..onTap = () => onRuleTap(rule.key, rule.labelAr))
            : null,
      ));
      cursor = match.end;
    }
    if (cursor < raw.length) {
      spans.add(_plain(
        raw.substring(cursor), fontSize, baseColor, fontFamily, backgroundColor,
      ));
    }
    return spans;
  }

  static TextSpan _plain(
    String text, double fontSize, Color color, String fontFamily, Color? bg,
  ) {
    return TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        height: 2.4,
        color: color,
        backgroundColor: bg,
      ),
    );
  }
}