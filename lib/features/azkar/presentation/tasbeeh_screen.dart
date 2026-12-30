// lib/features/azkar/presentation/tasbeeh_screen.dart
//
// pubspec.yaml — تأكد من وجود:
//   shared_preferences: ^2.3.0
//   just_audio: ^0.9.38          (موجود بالفعل)
//
// assets/audio/tick.mp3  ← صوت التكة (ضع ملف mp3 خفيف ~50kb)
// أضف في pubspec.yaml:
//   assets:
//     - assets/audio/tick.mp3

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:math' as math;

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen>
    with SingleTickerProviderStateMixin {
  // ─── الحالة ──────────────────────────────────────
  int _count      = 0;
  int _target     = 33;
  int _totalRounds= 0; // عدد الجولات المكتملة
  String _label   = 'سبحان الله';
  bool _soundOn   = true;

  // ─── الأذكار الجاهزة ─────────────────────────────
  static const List<Map<String, dynamic>> _presets = [
    {'label': 'سبحان الله',          'target': 33},
    {'label': 'الحمد لله',           'target': 33},
    {'label': 'الله أكبر',           'target': 34},
    {'label': 'لا إله إلا الله',     'target': 100},
    {'label': 'أستغفر الله',         'target': 100},
    {'label': 'الصلاة على النبي ﷺ', 'target': 100},
    {'label': 'لا حول ولا قوة إلا بالله', 'target': 99},
    {'label': 'حسبي الله',           'target': 7},
  ];

  // ─── الصوت ───────────────────────────────────────
  late AudioPlayer _player;

  // ─── ألوان ───────────────────────────────────────
  static const _emerald      = Color(0xFF1D9E75);
  static const _emeraldDark  = Color(0xFF0F6E56);
  static const _emeraldLight = Color(0xFFE1F5EE);
  static const _gold         = Color(0xFFBA7517);
  static const _goldLight    = Color(0xFFFAEEDA);
  static const _bg           = Color(0xFFFAFAF8);
  static const _textPrimary  = Color(0xFF1A1A1A);
  static const _textMuted    = Color(0xFF6B6B6B);
  static const _divider      = Color(0xFFEEEEEE);

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _loadSaved();
    _initAudio();
  }

  Future<void> _initAudio() async {
    try {
      await _player.setAsset('assets/audio/tick.mp3');
      await _player.setVolume(0.6);
    } catch (e) {
      debugPrint('⚠️ ملف الصوت غير موجود: $e');
    }
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _count       = prefs.getInt('tasbeeh_count')  ?? 0;
      _target      = prefs.getInt('tasbeeh_target') ?? 33;
      _totalRounds = prefs.getInt('tasbeeh_rounds') ?? 0;
      _label       = prefs.getString('tasbeeh_label') ?? 'سبحان الله';
      _soundOn     = prefs.getBool('tasbeeh_sound')  ?? true;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbeeh_count',    _count);
    await prefs.setInt('tasbeeh_target',   _target);
    await prefs.setInt('tasbeeh_rounds',   _totalRounds);
    await prefs.setString('tasbeeh_label', _label);
    await prefs.setBool('tasbeeh_sound',   _soundOn);
  }

  // ─── الضغطة الرئيسية ─────────────────────────────
  Future<void> _increment() async {
    HapticFeedback.lightImpact();

    // تشغيل الصوت
    if (_soundOn) {
      try {
        await _player.seek(Duration.zero);
        await _player.play();
      } catch (_) {}
    }

    setState(() {
      _count++;
      // اكتملت الجولة
      if (_count >= _target) {
        _totalRounds++;
        _count = 0;
        HapticFeedback.heavyImpact();
        _showRoundComplete();
      }
    });

    _save();
  }

  // ─── إعادة الضبط ─────────────────────────────────
  Future<void> _reset() async {
    HapticFeedback.mediumImpact();
    setState(() { _count = 0; });
    _save();
  }

  Future<void> _resetAll() async {
    HapticFeedback.mediumImpact();
    setState(() { _count = 0; _totalRounds = 0; });
    _save();
  }

  // ─── اكتمال جولة ─────────────────────────────────
  void _showRoundComplete() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'أحسنت! جولة $_totalRounds مكتملة 🎉',
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 14),
              textDirection: TextDirection.rtl,
            ),
          ],
        ),
        backgroundColor: _emerald,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─── اختيار الذكر ────────────────────────────────
  void _showPresetSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                  color: _divider,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),
            const Text(
              'اختر الذكر',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ..._presets.map((p) {
              final isSelected = p['label'] == _label;
              return ListTile(
                title: Text(
                  p['label'],
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    color: isSelected ? _emeraldDark : _textPrimary,
                    fontWeight: isSelected
                        ? FontWeight.w700
                        : FontWeight.normal,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _emeraldLight
                            : _bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${p['target']}×',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: isSelected ? _emeraldDark : _textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.check_circle_rounded,
                          color: _emerald, size: 20),
                    ],
                  ],
                ),
                onTap: () {
                  setState(() {
                    _label  = p['label'];
                    _target = p['target'];
                    _count  = 0;
                  });
                  _save();
                  Navigator.pop(context);
                },
              );
            }),
            // هدف مخصص
            ListTile(
              title: const Text(
                'هدف مخصص...',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    color: _gold),
              ),
              trailing: const Icon(Icons.edit_outlined,
                  color: _gold, size: 20),
              onTap: () {
                Navigator.pop(context);
                _showCustomTarget();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── هدف مخصص ────────────────────────────────────
  void _showCustomTarget() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('هدف مخصص',
            textAlign: TextAlign.right,
            style: TextStyle(fontFamily: 'Cairo')),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            hintText: 'أدخل العدد',
            hintStyle: const TextStyle(fontFamily: 'Cairo'),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _emerald, width: 1.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء',
                style: TextStyle(fontFamily: 'Cairo', color: _textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text);
              if (v != null && v > 0) {
                setState(() {
                  _target = v;
                  _count  = 0;
                });
                _save();
              }
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _emerald,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('حفظ',
                style: TextStyle(fontFamily: 'Cairo', color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  // ─── Build ───────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final progress = _target > 0 ? _count / _target : 0.0;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'المسبحة',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _emeraldDark,
          ),
        ),
        actions: [
          // زر الصوت
          IconButton(
            icon: Icon(
              _soundOn
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: _soundOn ? _emerald : _textMuted,
            ),
            onPressed: () {
              setState(() => _soundOn = !_soundOn);
              _save();
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.8),
          child: Container(height: 0.8, color: _divider),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 32),

                  // ── إحصائيات الجولات ──
                  if (_totalRounds > 0)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: _goldLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _gold.withOpacity(0.3), width: 1),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.repeat_rounded,
                              size: 16, color: _gold),
                          const SizedBox(width: 6),
                          Text(
                            'أتممت $_totalRounds جولة',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              color: _gold,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 32),

                  // ── الدائرة الرئيسية ──
                  GestureDetector(
                    onTap: _increment,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // دائرة التقدم
                        SizedBox(
                          width: 240,
                          height: 240,
                          child: CustomPaint(
                            painter: _CirclePainter(
                              progress: progress,
                              color: _emerald,
                              bgColor: _emeraldLight,
                            ),
                          ),
                        ),
                        // المحتوى الداخلي
                        Container(
                          width: 190,
                          height: 190,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: _emerald.withOpacity(0.15),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // العداد
                              Text(
                                '$_count',
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 64,
                                  fontWeight: FontWeight.w700,
                                  color: _emeraldDark,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'من $_target',
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 14,
                                  color: _textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── اسم الذكر ──
                  GestureDetector(
                    onTap: _showPresetSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: _emeraldLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _emerald.withOpacity(0.3), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.keyboard_arrow_down_rounded,
                              size: 18, color: _emeraldDark),
                          const SizedBox(width: 6),
                          Text(
                            _label,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _emeraldDark,
                            ),
                            textDirection: TextDirection.rtl,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  Text(
                    'اضغط الدائرة للتسبيح',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      color: _textMuted,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ── شريط المعلومات ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        _statCard(
                          label: 'المتبقي',
                          value: '${_target - _count}',
                          color: _emerald,
                        ),
                        const SizedBox(width: 12),
                        _statCard(
                          label: 'الهدف',
                          value: '$_target',
                          color: _gold,
                        ),
                        const SizedBox(width: 12),
                        _statCard(
                          label: 'الجولات',
                          value: '$_totalRounds',
                          color: const Color(0xFF7C3AED),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // ── أزرار التحكم ──
          _buildBottomBar(),
        ],
      ),
    );
  }

  // ─── بطاقة إحصائية ───────────────────────────────
  Widget _statCard({
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2), width: 1),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color,
                height: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                color: _textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── الشريط السفلي ───────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _divider, width: 0.8)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      child: Row(
        children: [
          // إعادة ضبط الكل
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    title: const Text('إعادة الضبط',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontFamily: 'Cairo')),
                    content: const Text(
                      'هل تريد مسح العداد والجولات؟',
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontFamily: 'Cairo'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('إلغاء',
                            style: TextStyle(
                                fontFamily: 'Cairo',
                                color: _textMuted)),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          _resetAll();
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade400,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('مسح',
                            style: TextStyle(
                                fontFamily: 'Cairo',
                                color: Colors.white)),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('إعادة الكل',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 13)),
              style: OutlinedButton.styleFrom(
                foregroundColor: _textMuted,
                side: const BorderSide(color: _divider),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // تغيير الذكر
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _showPresetSheet,
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text('تغيير الذكر',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 13)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _emerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── رسام الدائرة ────────────────────────────────
class _CirclePainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color bgColor;

  _CirclePainter({
    required this.progress,
    required this.color,
    required this.bgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    const strokeWidth = 10.0;

    // الخلفية
    final bgPaint = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // التقدم
    if (progress > 0) {
      final fgPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_CirclePainter old) =>
      old.progress != progress || old.color != color;
}