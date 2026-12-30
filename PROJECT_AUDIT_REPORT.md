# تقرير فحص مشروع "سكينة" (Sakina App)

الملف هذا مُعد ليمكن إرساله لذكاءٍ اصطناعي آخر أو مطور ليقرأ المشروع، يفهمه، يصلّح الأخطاء، ويطوّره ويضيف طبقة الأمان.

---

## 1. لمحة عامة
- اسم المشروع: sakina_app
- مسار رئيسي: [lib/main.dart](lib/main.dart#L1-L200)
- ملف التبعيات: [pubspec.yaml](pubspec.yaml#L1-L200)
- إعدادات بناء أندرويد: [android/build.gradle](android/build.gradle#L1-L200)
- نسخة SDK المحددة: `sdk: '>=3.4.0 <4.0.0'` (من `pubspec.yaml`)

## 2. بنية المشروع وملفات مهمة
- واجهة الدخول والتدفق الرئيسي: `lib/main.dart` — يهيّئ Firebase وقاعدة البيانات المحلية ونظام الإشعارات.
- مجلدات رئيسية: `lib/core/`, `lib/data/`, `lib/presentation/`, `lib/services/`, `lib/utils/`, `lib/widgets/`.
- بيانات ثابتة: `assets/data/azkar.json`.

## 3. التبعيات الملحوظة (من `pubspec.yaml`)
- Firebase: `firebase_core ^3.0.0`, `firebase_auth ^5.0.0`, `cloud_firestore ^5.0.0`, `firebase_storage ^12.4.10`.
- صوت وتشغيل: `just_audio`, `audio_session`.
- موقع/بوصلة: `geolocator`, `flutter_compass`.
- إشعارات: `flutter_local_notifications`, `timezone`, `flutter_timezone`.
- تخزين محلي وdb: `sqflite`, `shared_preferences`.
- شبكات: `http`, `dio`.
- 기타: `flutter_bloc`, `image_picker ^1.1.0` (ملاحظة: قد يكون قديمًا).

ملاحظات: تحقق من إصدارات الحزم باستخدام:

```bash
flutter pub outdated
flutter pub upgrade --major-versions
```

## 4. قضايا فورية ومواضع نقدية
1. مفاتيح/تهيئة Firebase مضمنَة صراحة في `lib/main.dart` داخل `FirebaseOptions` (يظهر `apiKey`, `appId`, `projectId`, `messagingSenderId`).
   - مخاطر: رغم أن `apiKey` للعميل ليس سراً مطلقًا، وجود معلومات التهيئة في السورس يسهّل إساءة الاستخدام. يجب التأكد من قيود المفتاح في وحدة تحكم Firebase واستخدام قواعد أمان Firestore/Storage.
   - اقتراح: استخدم `flutterfire` CLI لتوليد `firebase_options.dart` أو تحميل إعدادات عبر متغيرات بيئة وبناء CI.
   - مرجع: [lib/main.dart](lib/main.dart#L1-L200)

2. بعض الحزم قديمة أو غير متطابقة (مثال: `image_picker ^1.1.0`).
   - مخاطر: تعارضات ABI، أخطاء توافق مع `sdk` أو مع الإصدارات الحديثة من Android/iOS.

3. لا توجد ملفات اختبارات واضحة في `test/` سوى `widget_test.dart` عام.
   - اقتراح: إضافة اختبارات وحدة وويدجت أساسية، واختبارات تكامل إن أمكن.

4. لا يظهر وجود CI (GitHub Actions/Bitrise/Circle) في المستودع.
   - اقتراح: إضافة سير عمل CI لتشغيل `dart analyze`, `flutter test`, و`flutter build`/lint على PRs.

5. إعدادات الأندرويد الأساسية (مثل `compileSdkVersion`, `targetSdkVersion`, `minSdkVersion`) لم تُراجع هنا — راجع `android/app/build.gradle`.

### 4.1 حل مقترح لمشكلة إعادة التوجيه إلى شاشة الدخول بعد الإغلاق
- المشكلة المحتملة: الاعتماد فقط على `authStateChanges()` أثناء بدء التطبيق قد يعطي نتائج فارغة مؤقتًا قبل أن يعيد Firebase حالة الجلسة.
- الحل المطبق: تحديث `lib/main.dart` لاستخدام `FirebaseAuth.instance.currentUser` كنسخة احتياطية إذا عاد `snapshot.data` فارغًا.
- هذا يحسن احتمالية التعرّف على الجلسة المستمرة بعد إعادة فتح التطبيق.
- إذا استمرت المشكلة، فيجب التحقق من أن التطبيق لا ينفذ `signOut()` أو إعادة ضبط بيانات المصادقة عند الإغلاق، وأن قاعدة Firebase Auth تدعم استمرار الجلسة.

## 5. توصيات أمنية عملية (أولوية مرتفعة → منخفضة)
- عالٍ:
  - تفعيل قواعد أمان Firestore وStorage صرامة (مراجعة قواعد القراءة/الكتابة بحسب التوثيق).
  - تفعيل Firebase App Check لحماية خدمات Firebase من طلبات غير مصدّقة.
  - عدم حفظ أي أسرار حساسة في المستودع (مفاتيح الخدمة، JSON لService Accounts).
  - استخدام `flutter_secure_storage` لحفظ رموز الجلسة الحساسة بدلاً من `SharedPreferences` إذا كانت تُستخدم لذلك.
- متوسط:
  - تعطيل سجلّات حسّاسة (no verbose tokens/logs) في الإصدارات النهائية.
  - تفعيل R8/ProGuard وإجراءات تشفير/تعقيد الكود عند بناء الـ release.
  - مراجعة أذونات التطبيق: اطلب فقط ما تحتاجه (الموقع، الصوت، تخزين...).
- منخفض:
  - التفكير في Certificate Pinning عند الحاجة لأمان شبكات أعلى.
  - مراجعة إعدادات `android:usesCleartextTraffic` والتأكد من عدم السماح للـ cleartext.

## 6. خطة عمل مقترحة للتنفيذ (قابلة للإرسال لذكاء اصطناعي آخر)
الهدف: إصلاح القضايا الحرِجة، تحديث التبعيات، وتحسين الأمان.

خطوات تنفيذية مرتبة بالأولوية:

1) فوري (1-2 أيام)
- استبدال التهيئة المضمنة لـ Firebase باستخدام `flutterfire` أو قراءة الإعدادات من ملف مولّد لا يُرفع للمستودع.
- مراجعة قواعد Firestore/Storage في وحدة تحكم Firebase.
- تفعيل App Check وتهيئته.
- حذف أي مفاتيح حساسة أو نقلها إلى سريّات CI.

أوامر مساعدة:
```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=YOUR_PROJECT_ID
flutter pub get
```

2) تحديث التبعيات واختبار التوافق (1-3 أيام)
- تشغيل `flutter pub outdated` ورفع الحزم الرئيسة تدريجيًا مع تشغيل `flutter analyze` و`flutter test` بعد كل تحديث.

أوامر مساعدة:
```bash
flutter pub outdated
flutter pub upgrade --major-versions
dart analyze
flutter test
```

3) جودة الشيفرة & CI (1-2 أيام)
- تفعيل `flutter_lints` قواعد صارمة، إصلاح التحذيرات.
- إعداد GitHub Actions لتشغيل `dart analyze` و`flutter test` على كل PR.

نماذج ملفات CI جاهزة: ضع سؤالًا إذا تريد قالبًا جاهزًا لـ GitHub Actions.

4) أمان إضافي وHardening (1-3 أيام)
- تفعيل App Check، مراجعة أذونات، رَبط ProGuard/R8، تعطيل debug logging في الإصدارات.
- استخدام `flutter_secure_storage` لتخزين الأسرار المحلية.

5) اختبارات وتناسق (مستمر)
- كتابة اختبارات وحدة/تكامُل/ويدجت للميزات الأساسية: تسجيل دخول، تحميل الأذكار، تشغيل الصوت، الإشعارات.

## 7. قائمة تحقق (Checklist) للذكاء الاصطناعي أو المطور الذي سيعمل على المشروع
- [ ] تشغيل `flutter analyze` وإصلاح كل التحذيرات والـ errors الحرجة.
- [ ] تشغيل `flutter pub outdated` وتحديث الحزم المتوافقة.
- [ ] التحقق من `android/app/build.gradle` ورفع `compileSdkVersion` و`targetSdkVersion` إن لزم.
- [ ] إزالة/تقييد أي مفاتيح من المستودع وإعداد متغيرات بيئة في CI.
- [ ] تفعيل قواعد أمان Firebase وApp Check.
- [ ] إعداد GitHub Actions لتشغيل التحليل والاختبارات.
- [ ] إضافة اختبارات وحدة وويدجت أساسية.

## 8. ملفات لبدء العمل مباشرة (مواضع مقترحة للتعديل)
- تهيئة Firebase: [lib/main.dart](lib/main.dart#L1-L200)
- التبعيات: [pubspec.yaml](pubspec.yaml#L1-L200)
- إعدادات أندرويد: [android/build.gradle](android/build.gradle#L1-L200) و [android/app/build.gradle](android/app/build.gradle#L1-L200)

---

إذا رغبت، أقدر:
- أ) تنفيذ بعض الإصلاحات أوتوماتيكيًا (تحديث تبعيات آمنة، توليد `firebase_options.dart`, إعداد قالب GitHub Actions). 
- ب) تشغيل `dart analyze` ورفع تقرير تفصيلي عن الأخطاء والتحذيرات.
- ج) تنفيذ فحص أمني أعمق (مثل مراجعة قواعد Firestore، تحليل السجلات، فحص الـ AndroidManifest وNetwork Security Config).

أخبرني أي خيار تفضّل أبدأ به، أو أعطني إذنًا لأبدأ بتنفيذ التغييرات ذات الأولوية (وسأعد جدول تنفيذ مفصّل).