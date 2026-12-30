import 'package:flutter/material.dart';
// مسار الثيم الخاص بك لـ AppColors.ivory
import 'package:sakina_app/core/database/database_helper.dart';
import 'package:sakina_app/features/quran/presentation/quran_reading_screen.dart';

// تم تغيير اسم كلاس ألوان المصحف لعدم التعارض مع ألوان التطبيق الأساسية
class QuranUiColors {
  static const emerald = Color(0xFF1D9E75);
  static const emeraldLight = Color(0xFFE1F5EE);
  static const emeraldDark = Color(0xFF0F6E56);
  static const gold = Color(0xFFBA7517);
  static const surface = Color(0xFFFAFAF8);
  static const cardBg = Colors.white;
  static const textPrimary = Color(0xFF1A1A1A);
  static const textSecondary = Color(0xFF6B6B6B);
  static const divider = Color(0xFFEEEEEE);
  static const meccanBg = Color(0xFFFAEEDA);
  static const meccanText = Color(0xFF633806);
  static const medinanBg = Color(0xFFE6F1FB);
  static const medinanText = Color(0xFF0C447C);
}

class SurahsListScreen extends StatefulWidget {
  const SurahsListScreen({super.key});
  @override
  State<SurahsListScreen> createState() => _SurahsListScreenState();
}

class _SurahsListScreenState extends State<SurahsListScreen> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _all = [];
  List<Map<String, dynamic>> _filtered = [];
  int _tabIndex = 0; // 0=الكل  1=مكية  2=مدنية
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery('''
      SELECT surah_number,
             COUNT(*) as ayah_count
      FROM   quran
      GROUP  BY surah_number
      ORDER  BY surah_number
    ''');
    setState(() {
      _all = rows;
      _filtered = rows;
      _loading = false;
    });
  }

  void _applyFilter() {
    final q = _search.text.trim();
    setState(() {
      _filtered = _all.where((r) {
        final num = r['surah_number'] as int;
        final info = _surahMeta[num];
        if (info == null) return false;
        final matchTab = _tabIndex == 0
            ? true
            : _tabIndex == 1
                ? info['type'] == 'meccan'
                : info['type'] == 'medinan';
        final matchSearch = q.isEmpty || (info['name'] as String).contains(q);
        return matchTab && matchSearch;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: QuranUiColors.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            _buildTabs(),
            const SizedBox(height: 4),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: QuranUiColors.emerald))
                  : _filtered.isEmpty
                      ? _buildEmpty()
                      : _buildList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: QuranUiColors.cardBg,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Text(
            'القرآن الكريم',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: QuranUiColors.emeraldDark,
              fontFamily: 'Cairo',
            ),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: QuranUiColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: QuranUiColors.divider),
            ),
            child: TextField(
              controller: _search,
              onChanged: (_) => _applyFilter(),
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontSize: 14,
                  color: QuranUiColors.textPrimary,
                  fontFamily: 'Cairo'),
              decoration: const InputDecoration(
                hintText: 'ابحث عن سورة...',
                hintStyle: TextStyle(
                    color: QuranUiColors.textSecondary, fontFamily: 'Cairo'),
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                prefixIcon: Icon(Icons.search,
                    color: QuranUiColors.textSecondary, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    final labels = ['الكل', 'مكية', 'مدنية'];
    return Container(
      color: QuranUiColors.cardBg,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: List.generate(labels.length, (i) {
          final active = i == _tabIndex;
          return GestureDetector(
            onTap: () => setState(() {
              _tabIndex = i;
              _applyFilter();
            }),
            child: Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
              decoration: BoxDecoration(
                color: active ? QuranUiColors.emerald : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? QuranUiColors.emerald : QuranUiColors.divider,
                ),
              ),
              child: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Cairo',
                  color: active ? Colors.white : QuranUiColors.textSecondary,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      itemCount: _filtered.length,
      itemBuilder: (ctx, i) {
        final row = _filtered[i];
        final num = row['surah_number'] as int;
        final count = row['ayah_count'] as int;
        final meta = _surahMeta[num];
        if (meta == null) return const SizedBox.shrink();
        final isMeccan = meta['type'] == 'meccan';

        return _SurahCard(
          number: num,
          name: meta['name'] as String,
          transliteration: meta['transliteration'] as String,
          ayahCount: count,
          isMeccan: isMeccan,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => QuranReadingScreen(
                surahNumber: num,
                surahName: meta['name'] as String,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Text(
        'لا توجد نتائج',
        style: TextStyle(
            color: QuranUiColors.textSecondary,
            fontSize: 15,
            fontFamily: 'Cairo'),
      ),
    );
  }
}

class _SurahCard extends StatelessWidget {
  final int number;
  final String name;
  final String transliteration;
  final int ayahCount;
  final bool isMeccan;
  final VoidCallback onTap;

  const _SurahCard({
    required this.number,
    required this.name,
    required this.transliteration,
    required this.ayahCount,
    required this.isMeccan,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: QuranUiColors.cardBg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: QuranUiColors.divider, width: 0.8),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: QuranUiColors.emeraldLight,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$number',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: QuranUiColors.emeraldDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transliteration,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: QuranUiColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isMeccan
                                ? QuranUiColors.meccanBg
                                : QuranUiColors.medinanBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            isMeccan ? 'مكية' : 'مدنية',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Cairo',
                              color: isMeccan
                                  ? QuranUiColors.meccanText
                                  : QuranUiColors.medinanText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$ayahCount آية',
                          style: const TextStyle(
                            fontSize: 11,
                            color: QuranUiColors.textSecondary,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: QuranUiColors.textPrimary,
                  fontFamily: 'Cairo',
                ),
                textDirection: TextDirection.rtl,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _surahMeta = <int, Map<String, String>>{
  1: {'name': 'الفاتحة', 'transliteration': 'Al-Fatihah', 'type': 'meccan'},
  2: {'name': 'البقرة', 'transliteration': 'Al-Baqarah', 'type': 'medinan'},
  3: {'name': 'آل عمران', 'transliteration': "Ali 'Imran", 'type': 'medinan'},
  4: {'name': 'النساء', 'transliteration': "An-Nisa", 'type': 'medinan'},
  5: {'name': 'المائدة', 'transliteration': "Al-Ma'idah", 'type': 'medinan'},
  6: {'name': 'الأنعام', 'transliteration': "Al-An'am", 'type': 'meccan'},
  7: {'name': 'الأعراف', 'transliteration': "Al-A'raf", 'type': 'meccan'},
  8: {'name': 'الأنفال', 'transliteration': 'Al-Anfal', 'type': 'medinan'},
  9: {'name': 'التوبة', 'transliteration': 'At-Tawbah', 'type': 'medinan'},
  10: {'name': 'يونس', 'transliteration': 'Yunus', 'type': 'meccan'},
  11: {'name': 'هود', 'transliteration': 'Hud', 'type': 'meccan'},
  12: {'name': 'يوسف', 'transliteration': 'Yusuf', 'type': 'meccan'},
  13: {'name': 'الرعد', 'transliteration': "Ar-Ra'd", 'type': 'medinan'},
  14: {'name': 'إبراهيم', 'transliteration': 'Ibrahim', 'type': 'meccan'},
  15: {'name': 'الحجر', 'transliteration': 'Al-Hijr', 'type': 'meccan'},
  16: {'name': 'النحل', 'transliteration': 'An-Nahl', 'type': 'meccan'},
  17: {'name': 'الإسراء', 'transliteration': "Al-Isra", 'type': 'meccan'},
  18: {'name': 'الكهف', 'transliteration': 'Al-Kahf', 'type': 'meccan'},
  19: {'name': 'مريم', 'transliteration': 'Maryam', 'type': 'meccan'},
  20: {'name': 'طه', 'transliteration': 'Ta-Ha', 'type': 'meccan'},
  21: {'name': 'الأنبياء', 'transliteration': 'Al-Anbiya', 'type': 'meccan'},
  22: {'name': 'الحج', 'transliteration': 'Al-Hajj', 'type': 'medinan'},
  23: {'name': 'المؤمنون', 'transliteration': 'Al-Mu’minun', 'type': 'meccan'},
  24: {'name': 'النور', 'transliteration': 'An-Nur', 'type': 'medinan'},
  25: {'name': 'الفرقان', 'transliteration': 'Al-Furqan', 'type': 'meccan'},
  26: {'name': 'الشعراء', 'transliteration': 'Ash-Shu’ara', 'type': 'meccan'},
  27: {'name': 'النمل', 'transliteration': 'An-Naml', 'type': 'meccan'},
  28: {'name': 'القصص', 'transliteration': 'Al-Qasas', 'type': 'meccan'},
  29: {'name': 'العنكبوت', 'transliteration': 'Al-Ankabut', 'type': 'meccan'},
  30: {'name': 'الروم', 'transliteration': 'Ar-Rum', 'type': 'meccan'},
  31: {'name': 'لقمان', 'transliteration': 'Luqman', 'type': 'meccan'},
  32: {'name': 'السجدة', 'transliteration': 'As-Sajdah', 'type': 'meccan'},
  33: {'name': 'الأحزاب', 'transliteration': 'Al-Ahzab', 'type': 'medinan'},
  34: {'name': 'سبأ', 'transliteration': 'Saba', 'type': 'meccan'},
  35: {'name': 'فاطر', 'transliteration': 'Fatir', 'type': 'meccan'},
  36: {'name': 'يس', 'transliteration': 'Ya-Sin', 'type': 'meccan'},
  37: {'name': 'الصافات', 'transliteration': 'As-Saffat', 'type': 'meccan'},
  38: {'name': 'ص', 'transliteration': 'Sad', 'type': 'meccan'},
  39: {'name': 'الزمر', 'transliteration': 'Az-Zumar', 'type': 'meccan'},
  40: {'name': 'غافر', 'transliteration': 'Ghafir', 'type': 'meccan'},
  41: {'name': 'فصلت', 'transliteration': 'Fussilat', 'type': 'meccan'},
  42: {'name': 'الشورى', 'transliteration': 'Ash-Shura', 'type': 'meccan'},
  43: {'name': 'الزخرف', 'transliteration': 'Az-Zukhruf', 'type': 'meccan'},
  44: {'name': 'الدخان', 'transliteration': 'Ad-Dukhan', 'type': 'meccan'},
  45: {'name': 'الجاثية', 'transliteration': 'Al-Jathiyah', 'type': 'meccan'},
  46: {'name': 'الأحقاف', 'transliteration': 'Al-Ahqaf', 'type': 'meccan'},
  47: {'name': 'محمد', 'transliteration': 'Muhammad', 'type': 'medinan'},
  48: {'name': 'الفتح', 'transliteration': 'Al-Fath', 'type': 'medinan'},
  49: {'name': 'الحجرات', 'transliteration': 'Al-Hujurat', 'type': 'medinan'},
  50: {'name': 'ق', 'transliteration': 'Qaf', 'type': 'meccan'},
  51: {'name': 'الذاريات', 'transliteration': 'Ad-Dhariyat', 'type': 'meccan'},
  52: {'name': 'الطور', 'transliteration': 'At-Tur', 'type': 'meccan'},
  53: {'name': 'النجم', 'transliteration': 'An-Najm', 'type': 'meccan'},
  54: {'name': 'القمر', 'transliteration': 'Al-Qamar', 'type': 'meccan'},
  55: {'name': 'الرحمن', 'transliteration': 'Ar-Rahman', 'type': 'medinan'},
  56: {'name': 'الواقعة', 'transliteration': 'Al-Waqi’ah', 'type': 'meccan'},
  57: {'name': 'الحديد', 'transliteration': 'Al-Hadid', 'type': 'medinan'},
  58: {
    'name': 'المجادلة',
    'transliteration': 'Al-Mujadilah',
    'type': 'medinan'
  },
  59: {'name': 'الحشر', 'transliteration': 'Al-Hashr', 'type': 'medinan'},
  60: {
    'name': 'الممتحنة',
    'transliteration': 'Al-Mumtahanah',
    'type': 'medinan'
  },
  61: {'name': 'الصف', 'transliteration': 'As-Saff', 'type': 'medinan'},
  62: {'name': 'الجمعة', 'transliteration': 'Al-Jumu’ah', 'type': 'medinan'},
  63: {
    'name': 'المنافقون',
    'transliteration': 'Al-Munafiqun',
    'type': 'medinan'
  },
  64: {'name': 'التغابن', 'transliteration': 'At-Taghabun', 'type': 'medinan'},
  65: {'name': 'الطلاق', 'transliteration': 'At-Talaq', 'type': 'medinan'},
  66: {'name': 'التحريم', 'transliteration': 'At-Tahrim', 'type': 'medinan'},
  67: {'name': 'الملك', 'transliteration': 'Al-Mulk', 'type': 'meccan'},
  68: {'name': 'القلم', 'transliteration': 'Al-Qalam', 'type': 'meccan'},
  69: {'name': 'الحاقة', 'transliteration': 'Al-Haqqah', 'type': 'meccan'},
  70: {'name': 'المعارج', 'transliteration': 'Al-Ma’arij', 'type': 'meccan'},
  71: {'name': 'نوح', 'transliteration': 'Nuh', 'type': 'meccan'},
  72: {'name': 'الجن', 'transliteration': 'Al-Jinn', 'type': 'meccan'},
  73: {'name': 'المزمل', 'transliteration': 'Al-Muzzammil', 'type': 'meccan'},
  74: {'name': 'المدثر', 'transliteration': 'Al-Muddaththir', 'type': 'meccan'},
  75: {'name': 'القيامة', 'transliteration': 'Al-Qiyamah', 'type': 'meccan'},
  76: {'name': 'الإنسان', 'transliteration': 'Al-Insan', 'type': 'medinan'},
  77: {'name': 'المرسلات', 'transliteration': 'Al-Mursalat', 'type': 'meccan'},
  78: {'name': 'النبأ', 'transliteration': 'An-Naba', 'type': 'meccan'},
  79: {'name': 'النازعات', 'transliteration': 'An-Nazi’at', 'type': 'meccan'},
  80: {'name': 'عبس', 'transliteration': 'Abasa', 'type': 'meccan'},
  81: {'name': 'التكوير', 'transliteration': 'At-Takwir', 'type': 'meccan'},
  82: {'name': 'الإنفطار', 'transliteration': 'Al-Infitar', 'type': 'meccan'},
  83: {
    'name': 'المطففين',
    'transliteration': 'Al-Mutaffifin',
    'type': 'meccan'
  },
  84: {'name': 'الإنشقاق', 'transliteration': 'Al-Inshiqaq', 'type': 'meccan'},
  85: {'name': 'البروج', 'transliteration': 'Al-Buruj', 'type': 'meccan'},
  86: {'name': 'الطارق', 'transliteration': 'At-Tariq', 'type': 'meccan'},
  87: {'name': 'الأعلى', 'transliteration': 'Al-A’la', 'type': 'meccan'},
  88: {'name': 'الغاشية', 'transliteration': 'Al-Ghashiyah', 'type': 'meccan'},
  89: {'name': 'الفجر', 'transliteration': 'Al-Fajr', 'type': 'meccan'},
  90: {'name': 'البلد', 'transliteration': 'Al-Balad', 'type': 'meccan'},
  91: {'name': 'الشمس', 'transliteration': 'Ash-Shams', 'type': 'meccan'},
  92: {'name': 'الليل', 'transliteration': 'Al-Layl', 'type': 'meccan'},
  93: {'name': 'الضحى', 'transliteration': 'Ad-Duha', 'type': 'meccan'},
  94: {'name': 'الشرح', 'transliteration': 'Ash-Sharh', 'type': 'meccan'},
  95: {'name': 'التين', 'transliteration': 'At-Tin', 'type': 'meccan'},
  96: {'name': 'العلق', 'transliteration': 'Al-Alaq', 'type': 'meccan'},
  97: {'name': 'القدر', 'transliteration': 'Al-Qadr', 'type': 'meccan'},
  98: {'name': 'البينة', 'transliteration': 'Al-Bayyinah', 'type': 'medinan'},
  99: {'name': 'الزلزلة', 'transliteration': 'Az-Zalzalah', 'type': 'medinan'},
  100: {'name': 'العاديات', 'transliteration': 'Al-Adiyat', 'type': 'meccan'},
  101: {'name': 'القارعة', 'transliteration': 'Al-Qari’ah', 'type': 'meccan'},
  102: {'name': 'التكاثر', 'transliteration': 'At-Takathur', 'type': 'meccan'},
  103: {'name': 'العصر', 'transliteration': 'Al-Asr', 'type': 'meccan'},
  104: {'name': 'الهمزة', 'transliteration': 'Al-Humazah', 'type': 'meccan'},
  105: {'name': 'الفيل', 'transliteration': 'Al-Fil', 'type': 'meccan'},
  106: {'name': 'قريش', 'transliteration': 'Quraysh', 'type': 'meccan'},
  107: {'name': 'الماعون', 'transliteration': 'Al-Ma’un', 'type': 'meccan'},
  108: {'name': 'الكوثر', 'transliteration': 'Al-Kawthar', 'type': 'meccan'},
  109: {'name': 'الكافرون', 'transliteration': 'Al-Kafirun', 'type': 'meccan'},
  110: {'name': 'النصر', 'transliteration': 'An-Nasr', 'type': 'medinan'},
  111: {'name': 'المسد', 'transliteration': 'Al-Masad', 'type': 'meccan'},
  112: {'name': 'الإخلاص', 'transliteration': 'Al-Ikhlas', 'type': 'meccan'},
  113: {'name': 'الفلق', 'transliteration': 'Al-Falaq', 'type': 'meccan'},
  114: {'name': 'الناس', 'transliteration': 'An-Nas', 'type': 'meccan'},
};
