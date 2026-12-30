// lib/features/azkar/presentation/azkar_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:sakina_app/features/azkar/presentation/azkar_screen.dart';


class AzkarDetailScreen extends StatefulWidget {
  final AzkarCategory category;

  const AzkarDetailScreen({super.key, required this.category});

  @override
  State<AzkarDetailScreen> createState() => _AzkarDetailScreenState();
}

class _AzkarDetailScreenState extends State<AzkarDetailScreen> {
  // عداد لكل ذكر: key = id الذكر
  final Map<int, int> _counters = {};
  // الذكر الحالي المعروض (index)
  int _currentIndex = 0;

  static const _bg          = Color(0xFFFAFAF8);
  static const _textPrimary = Color(0xFF1A1A1A);
  static const _textMuted   = Color(0xFF6B6B6B);
  static const _divider     = Color(0xFFEEEEEE);

  @override
  void initState() {
    super.initState();
    // تهيئة العدادات
    for (final z in widget.category.azkar) {
      _counters[z.id] = 0;
    }
  }

  Color get _color => widget.category.color;
  Color get _lightColor => _color.withOpacity(0.1);

  Zikr get _current => widget.category.azkar[_currentIndex];
  int get _currentCount => _counters[_current.id] ?? 0;
  bool get _isDone => _currentCount >= _current.count;

  void _increment() {
    if (_isDone) return;
    HapticFeedback.lightImpact();
    setState(() => _counters[_current.id] = _currentCount + 1);
  }

  void _reset() {
    setState(() => _counters[_current.id] = 0);
  }

  void _next() {
    if (_currentIndex < widget.category.azkar.length - 1) {
      setState(() => _currentIndex++);
    }
  }

  void _prev() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              size: 18, color: Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.category.title,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _color,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.8),
          child: Container(height: 0.8, color: _divider),
        ),
      ),
      body: Column(
        children: [
          // شريط التقدم
          _buildProgressBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildZikrCard(),
                  const SizedBox(height: 20),
                  _buildCounter(),
                  const SizedBox(height: 20),
                  _buildFadl(),
                ],
              ),
            ),
          ),
          _buildNavBar(),
        ],
      ),
    );
  }

  // ─── شريط التقدم ─────────────────────────────────
  Widget _buildProgressBar() {
    final total = widget.category.azkar.length;
    final done  = _counters.entries
        .where((e) {
          final z = widget.category.azkar
              .firstWhere((z) => z.id == e.key, orElse: () => widget.category.azkar.first);
          return e.value >= z.count;
        })
        .length;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$done / $total مكتمل',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  color: _color,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${_currentIndex + 1} / $total',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  color: Color(0xFF6B6B6B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total > 0 ? (_currentIndex + 1) / total : 0,
              backgroundColor: _lightColor,
              color: _color,
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }

  // ─── بطاقة الذكر ─────────────────────────────────
  Widget _buildZikrCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: _color.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // المصدر
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _lightColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _current.source,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                color: _color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // نص الذكر
          Text(
            _current.text,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 20,
              height: 2.0,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 16),
          // زر نسخ
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: _current.text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم نسخ الذكر',
                        style: TextStyle(fontFamily: 'Cairo')),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              child: Icon(Icons.copy_outlined,
                  size: 18, color: _textMuted),
            ),
          ),
        ],
      ),
    );
  }

  // ─── العداد ──────────────────────────────────────
  Widget _buildCounter() {
    final remaining = _current.count - _currentCount;

    return Column(
      children: [
        // الدائرة
        GestureDetector(
          onTap: _increment,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isDone ? _color : Colors.white,
              border: Border.all(
                color: _isDone ? _color : _color.withOpacity(0.3),
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: _color.withOpacity(_isDone ? 0.3 : 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isDone)
                  const Icon(Icons.check_rounded,
                      color: Colors.white, size: 40)
                else ...[
                  Text(
                    '$_currentCount',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: _color,
                      height: 1,
                    ),
                  ),
                  Text(
                    'من ${_current.count}',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      color: _color.withOpacity(0.7),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // النص التوجيهي
        Text(
          _isDone
              ? 'أحسنت! انتقل للتالي'
              : 'اضغط للعدّ — تبقّى $remaining',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 13,
            color: _isDone ? _color : _textMuted,
            fontWeight: _isDone ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        const SizedBox(height: 8),
        // زر إعادة
        if (_currentCount > 0)
          TextButton.icon(
            onPressed: _reset,
            icon: Icon(Icons.refresh_rounded, size: 16, color: _textMuted),
            label: const Text('إعادة',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    color: Color(0xFF6B6B6B))),
          ),
      ],
    );
  }

  // ─── الفضل ───────────────────────────────────────
  Widget _buildFadl() {
    if (_current.fadl.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _lightColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text(
                'الفضل',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.star_rounded, size: 16, color: _color),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _current.fadl,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              height: 1.8,
              color: Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }

  // ─── شريط التنقل ─────────────────────────────────
  Widget _buildNavBar() {
    final isFirst = _currentIndex == 0;
    final isLast  = _currentIndex == widget.category.azkar.length - 1;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE), width: 0.8)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Row(
        children: [
          // التالي
          Expanded(
            child: ElevatedButton.icon(
              onPressed: isLast ? null : _next,
              icon: const Icon(Icons.arrow_back_ios_rounded, size: 16),
              label: const Text('التالي',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _color,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFEEEEEE),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // السابق
          Expanded(
            child: OutlinedButton.icon(
              onPressed: isFirst ? null : _prev,
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              label: const Text('السابق',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 14)),
              style: OutlinedButton.styleFrom(
                foregroundColor: _color,
                disabledForegroundColor: const Color(0xFFBBBBBB),
                side: BorderSide(
                  color: isFirst
                      ? const Color(0xFFEEEEEE)
                      : _color.withOpacity(0.4),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}