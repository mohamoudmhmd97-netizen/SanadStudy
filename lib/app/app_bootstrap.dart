// lib/app/app_bootstrap.dart
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sakina_app/core/notifications/notification_service.dart';

/// تهيئة التطبيق بنمط Local-First:
/// أي فشل في الخدمات السحابية لا يمنع عمل القرآن أو الأذكار أو مواقيت الصلاة محلياً.
class AppBootstrap {
  AppBootstrap._();

  static const FirebaseOptions _firebaseOptions = FirebaseOptions(
    apiKey: 'AIzaSyDnGS4bTPvBKjEZboEugK1SEL9GspLpeik',
    appId: '1:684795733943:android:bd4874ce108104fbfc6a32',
    messagingSenderId: '684795733943',
    projectId: 'stormcode',
    storageBucket: 'stormcode.firebasestorage.app',
  );

  static Future<void> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    await _initFirebaseOptional();
    await _initNotificationsOptional();
  }

  static Future<void> _initFirebaseOptional() async {
    try {
      await Firebase.initializeApp(options: _firebaseOptions);
    } catch (e, stack) {
      debugPrint('Optional cloud initialization failed: $e');
      debugPrintStack(stackTrace: stack);
    }
  }

  static Future<void> _initNotificationsOptional() async {
    try {
      await NotificationService.instance.initNotification();
    } catch (e, stack) {
      debugPrint('Notification initialization failed: $e');
      debugPrintStack(stackTrace: stack);
    }
  }
}
