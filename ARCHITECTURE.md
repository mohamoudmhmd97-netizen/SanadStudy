# معمارية تطبيق سكينة (Feature-First Architecture)

تمت إعادة هيكلة مجلد `lib/` بالكامل ليكون قابلاً للتوسع والمنافسة مع الحفاظ على مبدأ **Local-First**:

```text
lib/
├── main.dart
├── app/            # startup, navigation, theme
│   ├── app.dart
│   ├── app_bootstrap.dart
│   ├── app_router.dart
│   └── theme/
│       ├── app_colors.dart
│       ├── app_theme.dart
│       └── theme_service.dart
├── core/           # database, location, notifications, audio, settings, streak, utils
│   ├── audio/
│   ├── database/
│   ├── location/
│   ├── notifications/
│   ├── settings/
│   ├── streak/
│   └── utils/
└── features/
    ├── prayer/     # times, adhan, qibla
    ├── quran/      # reading, tafsir, audio, bookmarks
    ├── azkar/      # azkar, tasbeeh
    ├── hadith/     # authentic collection, search, favorites
    ├── mosques/    # nearby mosques via OpenStreetMap + Maps launch
    ├── community/  # groups, direct chat, polls, friends
    └── account/    # profile, login, phone verification
```

## أبرز التحسينات والتصحيحات المنفذة

1. **إزالة التكرارات والملفات التالفة**:
   - حذف النسخة القديمة غير المستخدمة `lib/core/services/audio_player_service.dart` وتوحيد مشغّل الصوت في `core/audio/audio_player_service.dart`.
   - حذف الملف الفارغ `lib/presentation/path/to/your/quran_reading_screen.dart`.
   - إزالة مجلد الكاش `android/.gradle/` وملف `concat_lib.py` من النسخة المعبأة.
2. **توحيد الاستيرادات (`package:sakina_app/...`)**:
   - إصلاح الاستيراد المكسور الذي كان موجوداً في `bookmarks_screen.dart`.
   - تحويل كل الاستيرادات النسبية المتشابكة إلى مسارات مطلقة داخل الحزمة.
3. **إضافة الوحدات التنافسية المفقودة**:
   - `core/location/location_service.dart` مع تخزين مؤقت واحتياطي آمن.
   - `features/prayer/services/adhan_service.dart` و `qibla_screen.dart`.
   - `features/hadith/` (موديل + مستودع محلي + شاشة بحث ومفضلة ومشاركة).
   - `features/mosques/` (بحث عن أقرب المساجد + فتح الاتجاهات في الخرائط).
   - `app/app_router.dart` مع `HomeShell` يدعم الوضع الداكن بالكامل و5 تبويبات مريحة + شاشة استكشاف شاملة.
4. **خطوات التشغيل بعد فك الضغط**:
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   ```
