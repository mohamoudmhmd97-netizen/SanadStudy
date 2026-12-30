// lib/features/account/presentation/profile_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sakina_app/app/theme/theme_service.dart';
import 'package:sakina_app/core/settings/settings_service.dart';
import 'package:sakina_app/features/quran/presentation/bookmarks_screen.dart';
import 'package:sakina_app/features/community/presentation/direct_chat_screen.dart';
import 'package:sakina_app/features/community/presentation/community_screen.dart'; // للتنقل للدردشة المباشرة

User? _safeCurrentUser() {
  try {
    return FirebaseAuth.instance.currentUser;
  } catch (_) {
    return null;
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  static const _emerald = Color(0xFF1D9E75);
  static const _emeraldDark = Color(0xFF0F6E56);
  static const _gold = Color(0xFFBA7517);

  int _totalAyahsRead = 0;
  int _totalSurahsRead = 0;
  int _streakDays = 0;
  int _tasbeehCount = 0;
  bool _isAdhanEnabled = true;
  String? _profileImagePath;

  late AnimationController _headerAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _headerAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..forward();
    _fadeAnim = CurvedAnimation(parent: _headerAnim, curve: Curves.easeOut);
    _loadAllData();
  }

  @override
  void dispose() {
    _headerAnim.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    final prefs = await SharedPreferences.getInstance();
    // تم نقل await هنا خارج setState، لأن دالة setState() لا يمكن أن تكون async
    final adhanEnabled = await SettingsService.isNotificationsEnabled();

    if (!mounted) return;
    setState(() {
      _totalAyahsRead = prefs.getInt('stats_ayahs_read') ?? 0;
      _totalSurahsRead = prefs.getInt('stats_surahs_read') ?? 0;
      _streakDays = prefs.getInt('stats_streak_days') ?? 1;
      _tasbeehCount = prefs.getInt('stats_tasbeeh_total') ?? 0;
      _isAdhanEnabled = adhanEnabled;
      _profileImagePath = prefs.getString('profile_image_path');
    });
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await ImagePicker()
          .pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (pickedFile != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('profile_image_path', pickedFile.path);
        setState(() => _profileImagePath = pickedFile.path);
        _snack('تم تحديث الصورة الشخصية ✓', _emerald);
      }
    } catch (_) {
      _snack('فشل اختيار الصورة، تأكد من الصلاحيات', Colors.redAccent);
    }
  }

  Future<void> _toggleDarkMode(bool value) async {
    await ThemeService.instance.toggleTheme(value);
    setState(() {});
    _snack(value ? '🌙 تم تفعيل الوضع الليلي' : '☀️ تم تفعيل الوضع النهاري',
        _emerald);
  }

  Future<void> _toggleAdhan(bool value) async {
    await SettingsService.setNotificationsEnabled(value);
    setState(() => _isAdhanEnabled = value);
    _snack(
      value ? '🔔 تم تفعيل تنبيهات الأذان' : '🔕 تم إيقاف تنبيهات الأذان',
      value ? _emerald : Colors.orange,
    );
  }

  Future<void> _shareApp() async {
    HapticFeedback.lightImpact();
    await Share.share(
      '📖 تطبيق سكينة — رفيقك الروحي اليومي\n\n'
      '✅ قرآن كريم كامل بصوت كبار القراء\n'
      '✅ مواقيت الصلاة الدقيقة واتجاه القبلة\n'
      '✅ أذكار الصباح والمساء والمسبحة الإلكترونية\n\n'
      '🔗 حمّله مجاناً: https://sakina-app.com\n\n'
      '﴿ وَٱذۡكُرُواْ ٱللَّهَ كَثِيرًا لَّعَلَّكُمۡ تُفۡلِحُونَ ﴾\n\n'
      'شاركه ليكون صدقة جارية 🤍',
      subject: 'تطبيق سكينة — تطبيق إسلامي شامل',
    );
  }

  Future<void> _shareAyah() async {
    HapticFeedback.lightImpact();
    await Share.share(
      '﴿ إِنَّ مَعَ ٱلۡعُسۡرِ يُسۡرًا ﴾\n'
      'سورة الشرح — الآية ٦\n\n'
      'شاركها من تطبيق سكينة 📖',
    );
  }

  Future<void> _resetStats() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('إعادة ضبط الإحصائيات',
            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
            textDirection: TextDirection.rtl),
        content: const Text(
            'سيتم حذف جميع بيانات القراءة والتسبيح. هل أنت متأكد؟',
            style: TextStyle(fontFamily: 'Cairo'),
            textDirection: TextDirection.rtl),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء',
                  style: TextStyle(fontFamily: 'Cairo', color: Colors.grey))),
          ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إعادة ضبط',
                  style: TextStyle(fontFamily: 'Cairo', color: Colors.white))),
        ],
      ),
    );
    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('stats_ayahs_read');
      await prefs.remove('stats_surahs_read');
      await prefs.remove('stats_streak_days');
      await prefs.remove('stats_tasbeeh_total');
      await _loadAllData();
      _snack('تمت إعادة ضبط الإحصائيات', Colors.orange);
    }
  }

  void _showEditNameSheet(BuildContext context, Color textColor, bool isDark) {
    final ctrl = TextEditingController(text: _safeCurrentUser()?.displayName ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _handle(),
          const SizedBox(height: 20),
          Text('تعديل الاسم',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textColor)),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            textDirection: TextDirection.rtl,
            style: TextStyle(fontFamily: 'Cairo', color: textColor),
            decoration: InputDecoration(
              hintText: 'اكتب اسمك...',
              hintStyle:
                  const TextStyle(fontFamily: 'Cairo', color: Colors.grey),
              filled: true,
              fillColor:
                  isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F7FA),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final newName = ctrl.text.trim();
                if (newName.isEmpty) return;
                await _safeCurrentUser()?.updateDisplayName(newName);
                if (context.mounted) Navigator.pop(context);
                setState(() {});
                _snack('تم تحديث الاسم ✓', _emerald);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _emerald,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('حفظ',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontSize: 15)),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final isDark = ThemeService.instance.isDarkMode;
        final bgColor =
            isDark ? const Color(0xFF121212) : const Color(0xFFF5F7FA);
        final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
        final mutedColor = isDark ? Colors.white60 : const Color(0xFF6B6B6B);
        final divColor = isDark ? Colors.white12 : const Color(0xFFEEEEEE);

        final user = _safeCurrentUser();
        final name = user?.displayName ?? 'عبد الله';
        final email = user?.email ?? 'استخدام محلي — دون حساب';

        return Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // ── Header ──────────────────────────────────────────────
                  FadeTransition(
                    opacity: _fadeAnim,
                    child: _buildHeader(name, email, isDark),
                  ),
                  const SizedBox(height: 16),

                  // ── الإحصائيات ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildStatsRow(
                        cardColor, textColor, mutedColor, divColor),
                  ),
                  const SizedBox(height: 20),

                  // ── الإعدادات (الترتيب الأصلي) ──────────────────────────
                  _sectionLabel('الإعدادات', mutedColor),
                  _buildCard(cardColor, divColor, [
                    _tile(
                      icon: Icons.notifications_active_outlined,
                      color: _emerald,
                      title: 'تنبيهات الأذان',
                      subtitle: 'إشعار تلقائي عند كل أذان',
                      textColor: textColor,
                      trailing: Switch.adaptive(
                          value: _isAdhanEnabled,
                          onChanged: _toggleAdhan,
                          activeColor: _emerald),
                    ),
                    _tile(
                      icon: Icons.dark_mode_outlined,
                      color: Colors.indigo,
                      title: 'الوضع الليلي',
                      subtitle: isDark ? 'مفعّل' : 'غير مفعّل',
                      textColor: textColor,
                      trailing: Switch.adaptive(
                          value: isDark,
                          onChanged: _toggleDarkMode,
                          activeColor: _emerald),
                    ),
                    _tile(
                      icon: Icons.text_fields_rounded,
                      color: _emerald,
                      title: 'حجم خط القرآن',
                      subtitle: 'ضبط حجم النص في شاشة القراءة',
                      textColor: textColor,
                      onTap: () => _showFontSheet(context, isDark, textColor),
                    ),
                    // ✅ المرجعيات في الإعدادات كما في الأصل
                    _tile(
                      icon: Icons.bookmark_outline_rounded,
                      color: _gold,
                      title: 'المرجعيات المحفوظة',
                      subtitle: 'عرض الآيات التي حفظتها',
                      textColor: textColor,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BookmarksScreen()),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // ── الحساب ──────────────────────────────────────────────
                  _sectionLabel('الحساب', mutedColor),
                  _buildCard(cardColor, divColor, [
                    _tile(
                      icon: Icons.person_outline_rounded,
                      color: _emerald,
                      title: 'تعديل الاسم',
                      subtitle: name,
                      textColor: textColor,
                      onTap: () =>
                          _showEditNameSheet(context, textColor, isDark),
                    ),
                    _tile(
                      icon: Icons.bar_chart_rounded,
                      color: const Color(0xFF3C7EF0),
                      title: 'إعادة ضبط الإحصائيات',
                      subtitle: 'حذف بيانات القراءة والتسبيح',
                      textColor: textColor,
                      onTap: _resetStats,
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // ── المجتمع والمشاركة ────────────────────────────────────
                  _sectionLabel('المجتمع والمشاركة', mutedColor),
                  _buildCard(cardColor, divColor, [
                    _tile(
                      icon: Icons.share_rounded,
                      color: _gold,
                      title: 'شارك التطبيق',
                      subtitle: 'صدقة جارية — شارك مع أهلك وأصدقائك',
                      textColor: textColor,
                      onTap: _shareApp,
                    ),
                    _tile(
                      icon: Icons.format_quote_rounded,
                      color: _gold,
                      title: 'شارك آية اليوم',
                      subtitle: 'أرسل آية كريمة لمن تحب',
                      textColor: textColor,
                      onTap: _shareAyah,
                    ),
                    _tile(
                      icon: Icons.star_rounded,
                      color: Colors.amber,
                      title: 'قيّم التطبيق ⭐',
                      subtitle: 'دعمك يساعدنا على الاستمرار',
                      textColor: textColor,
                      onTap: () {},
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // ── معلومات ─────────────────────────────────────────────
                  _sectionLabel('معلومات', mutedColor),
                  _buildCard(cardColor, divColor, [
                    _tile(
                      icon: Icons.info_outline_rounded,
                      color: Colors.grey,
                      title: 'عن سكينة',
                      subtitle: 'الإصدار 1.0.0 — تطوير بحب لوجه الله 🤍',
                      textColor: textColor,
                      onTap: () => _showAboutSheet(context, isDark),
                    ),
                    _tile(
                      icon: Icons.logout_rounded,
                      color: Colors.redAccent,
                      title: 'تسجيل الخروج',
                      subtitle: 'الخروج من الحساب الحالي',
                      textColor: textColor,
                      onTap: () => _confirmSignOut(context),
                    ),
                  ]),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────
  Widget _buildHeader(String name, String email, bool isDark) {
    final initial = name.isNotEmpty ? name[0] : 'ع';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_emerald, _emeraldDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(children: [
        Stack(children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 12)
              ],
            ),
            child: CircleAvatar(
              radius: 52,
              backgroundColor: Colors.white24,
              backgroundImage: _profileImagePath != null
                  ? FileImage(File(_profileImagePath!))
                  : null,
              child: _profileImagePath == null
                  ? Text(initial,
                      style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontFamily: 'Cairo'))
                  : null,
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration:
                    const BoxDecoration(color: _gold, shape: BoxShape.circle),
                child: const Icon(Icons.camera_alt_rounded,
                    size: 16, color: Colors.white),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Text(name,
            style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
        const SizedBox(height: 4),
        Text(email,
            style: const TextStyle(
                fontFamily: 'Cairo', fontSize: 13, color: Colors.white70)),
      ]),
    );
  }

  // ─── Stats ────────────────────────────────────────────────────────────────
  Widget _buildStatsRow(Color card, Color text, Color muted, Color div) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)
        ],
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          GestureDetector(
            onTap: _resetStats,
            child: Text('إعادة ضبط',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11,
                    color: Colors.redAccent.withOpacity(0.7))),
          ),
          Text('إحصائياتك',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: text)),
        ]),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _statItem(
              '$_totalAyahsRead', 'آية', Icons.menu_book_rounded, text, muted),
          Container(width: 1, height: 44, color: div),
          _statItem(
              '$_totalSurahsRead', 'سورة', Icons.bookmark_rounded, text, muted),
          Container(width: 1, height: 44, color: div),
          _statItem('$_streakDays', 'يوم', Icons.local_fire_department_rounded,
              text, muted),
          Container(width: 1, height: 44, color: div),
          _statItem(
              '$_tasbeehCount', 'تسبيحة', Icons.repeat_rounded, text, muted),
        ]),
      ]),
    );
  }

  Widget _statItem(
      String val, String label, IconData icon, Color text, Color muted) {
    return Column(children: [
      Icon(icon, color: _gold, size: 20),
      const SizedBox(height: 4),
      Text(val,
          style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: text)),
      Text(label,
          style: TextStyle(fontFamily: 'Cairo', fontSize: 10, color: muted)),
    ]);
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────
  Widget _sectionLabel(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(title,
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color)),
      ),
    );
  }

  Widget _buildCard(Color card, Color div, List<Widget> items) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((e) {
          final isLast = e.key == items.length - 1;
          return Column(children: [
            e.value,
            if (!isLast)
              Divider(height: 1, indent: 16, endIndent: 16, color: div),
          ]);
        }).toList(),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required Color color,
    required String title,
    required Color textColor,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title,
          style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textColor)),
      subtitle: subtitle != null
          ? Text(subtitle,
              style: const TextStyle(
                  fontFamily: 'Cairo', fontSize: 12, color: Color(0xFF6B6B6B)))
          : null,
      trailing: trailing ??
          (onTap != null
              ? const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: Color(0xFF6B6B6B))
              : null),
      onTap: onTap,
    );
  }

  Widget _handle() => Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2)),
        ),
      );

  void _showFontSheet(BuildContext context, bool isDark, Color textColor) {
    double size = 22;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _handle(),
            const SizedBox(height: 20),
            Text('حجم الخط',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textColor)),
            const SizedBox(height: 16),
            Row(children: [
              const Icon(Icons.text_fields, size: 16, color: Colors.grey),
              Expanded(
                  child: Slider(
                value: size,
                min: 16,
                max: 32,
                divisions: 8,
                activeColor: _emerald,
                onChanged: (v) => setLocal(() => size = v),
              )),
              const Icon(Icons.text_fields, size: 24, color: Colors.grey),
            ]),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF2A2A2A) : const Color(0xFFFAFAF8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Cairo', fontSize: size, color: textColor),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setDouble('quran_font_size', size);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _snack('تم حفظ حجم الخط ✓', _emerald);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _emerald,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('حفظ',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 15)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _showAboutSheet(BuildContext context, bool isDark) {
    final bg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final tc = isDark ? Colors.white : const Color(0xFF1A1A1A);
    showModalBottomSheet(
      context: context,
      backgroundColor: bg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _handle(),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: _emerald.withOpacity(0.1), shape: BoxShape.circle),
            child:
                const Icon(Icons.menu_book_rounded, color: _emerald, size: 40),
          ),
          const SizedBox(height: 16),
          const Text('سكينة',
              style: TextStyle(
                  fontFamily: 'Amiri', fontSize: 32, color: _emeraldDark)),
          const SizedBox(height: 4),
          const Text('الإصدار 1.0.0',
              style: TextStyle(
                  fontFamily: 'Cairo', fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 16),
          Text(
            'تطبيق إسلامي شامل يجمع القرآن الكريم\nبتلاواته الصوتية ومواقيت الصلاة\nواتجاه القبلة والأذكار اليومية',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Cairo', fontSize: 14, color: tc, height: 1.7),
          ),
          const SizedBox(height: 20),
          const Text(
            '﴿ وَٱذۡكُرُواْ ٱللَّهَ كَثِيرًا لَّعَلَّكُمۡ تُفۡلِحُونَ ﴾',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Amiri', fontSize: 18, color: _emeraldDark),
          ),
          const SizedBox(height: 8),
          const Text('تطوير بحب لوجه الله 🤍',
              style: TextStyle(
                  fontFamily: 'Cairo', fontSize: 13, color: Colors.grey)),
        ]),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('تسجيل الخروج',
            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
            textDirection: TextDirection.rtl),
        content: const Text('هل أنت متأكد؟',
            style: TextStyle(fontFamily: 'Cairo'),
            textDirection: TextDirection.rtl),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء',
                  style: TextStyle(fontFamily: 'Cairo', color: Colors.grey))),
          ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('خروج',
                  style: TextStyle(fontFamily: 'Cairo', color: Colors.white))),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await FirebaseAuth.instance.signOut();
        if (!context.mounted) return;
        _snack('تم تسجيل الخروج. ما زالت الميزات المحلية متاحة.', _emerald);
      } catch (_) {
        if (context.mounted) {
          _snack('تعذر تسجيل الخروج من الحساب السحابي.', Colors.redAccent);
        }
      }
    }
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
      backgroundColor: color,
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }
}

// ════════════════════════════════════════════════════════════════
//  شاشة ملف مستخدم آخر — تُفتح من المجتمع (راسله)
// ════════════════════════════════════════════════════════════════
class OtherUserProfileScreen extends StatelessWidget {
  final String uid;
  final String displayName;
  final String? photoPath;

  const OtherUserProfileScreen({
    super.key,
    required this.uid,
    required this.displayName,
    this.photoPath,
  });

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF1D9E75);
    const emeraldDark = Color(0xFF0F6E56);
    const emeraldLight = Color(0xFFE1F5EE);

    final me = _safeCurrentUser();
    final initials = displayName
        .trim()
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0] : '')
        .take(2)
        .join();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(displayName,
            style: const TextStyle(
                fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF1A1A1A),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // صورة البروفايل
              CircleAvatar(
                radius: 52,
                backgroundColor: emeraldLight,
                backgroundImage:
                    photoPath != null ? FileImage(File(photoPath!)) : null,
                child: photoPath == null
                    ? Text(initials,
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: emeraldDark,
                            fontFamily: 'Cairo'))
                    : null,
              ),
              const SizedBox(height: 16),
              Text(displayName,
                  style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A))),
              const SizedBox(height: 32),

              // زر راسله (يفتح محادثة مباشرة)
              if (me != null && me.uid != uid)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      // إنشاء chatId موحد بين المستخدمين
                      final ids = [me.uid, uid]..sort();
                      final chatId = ids.join('_');

                      // تأكد من وجود وثيقة المحادثة
                      final ref = FirebaseFirestore.instance
                          .collection('direct_chats')
                          .doc(chatId);
                      final doc = await ref.get();
                      if (!doc.exists) {
                        await ref.set({
                          'participants': [me.uid, uid],
                          'participantsNames': {
                            me.uid: me.displayName ?? 'مجهول',
                            uid: displayName,
                          },
                          'lastMessage': '',
                          'lastMessageAt': FieldValue.serverTimestamp(),
                          'lastSenderId': '',
                          'unreadCount': {me.uid: 0, uid: 0},
                        });
                      }

                      if (context.mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DirectChatScreen(
                              chatId: chatId,
                              otherName: displayName,
                              otherUid: uid,
                              currentUser: me,
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.message_rounded),
                    label: const Text('راسله',
                        style: TextStyle(fontFamily: 'Cairo', fontSize: 15)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

