import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sakina_app/app/theme/app_theme.dart';
import 'package:sakina_app/app/app_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  FirebaseAuth? _auth;
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _nameController = TextEditingController(); // متحكم الاسم
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _isSignUp = false;

  @override
  void initState() {
    super.initState();
    try {
      _auth = FirebaseAuth.instance;
    } catch (_) {
      _auth = null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = _auth;
    if (auth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خدمة الحساب غير متاحة الآن. يمكنك متابعة استخدام التطبيق محليًا.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      if (_isSignUp) {
        // إنشاء الحساب بـ البريد وكلمة المرور
        UserCredential userCredential = await auth.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        
        // تحديث اسم المستخدم في ملف الفايربيز الشخصي فوراً
        await userCredential.user?.updateDisplayName(_nameController.text.trim());
      } else {
        // تسجيل الدخول العادي
        await auth.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      }

      if (!mounted) return;
      
      // ✅ تم تصحيح اسم الشاشة هنا إلى الاسم الجديد المحدث
      navigator.pushReplacement(
        MaterialPageRoute(builder: (context) => const HomeShell()),
      );
      
    } on FirebaseAuthException catch (e) {
      String errorMessage = "حدث خطأ ما، يرجى المحاولة لاحقاً";
      if (e.code == 'user-not-found') errorMessage = "هذا البريد الإلكتروني غير مسجل";
      if (e.code == 'wrong-password') errorMessage = "كلمة المرور غير صحيحة";
      if (e.code == 'email-already-in-use') errorMessage = "هذا الحساب مسجل بالفعل";
      
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(errorMessage, style: const TextStyle(fontFamily: 'Cairo'))),
      );
    } catch (_) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('تعذر الاتصال بخدمة الحساب. تحقق من الإنترنت ثم أعد المحاولة.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "سَكينة",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 8),  Text(
                  _isSignUp ? "إنشاء حساب جديد لحفظ تقدمك" : "مرحباً بك، سجل دخولك للمتابعة",
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 40),

                // حقل الاسم: يظهر فقط عند اختيار إنشاء حساب جديد
                if (_isSignUp) ...[
                  TextFormField(
                    controller: _nameController,
                    keyboardType: TextInputType.name,
                    decoration: InputDecoration(
                      labelText: "الاسم الكامل",
                      labelStyle: const TextStyle(fontFamily: 'Cairo'),
                      prefixIcon: const Icon(Icons.person, color: AppColors.primaryGreen),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    validator: (value) => (value == null || value.trim().isEmpty) ? "يرجى إدخال اسمك" : null,
                  ),
                  const SizedBox(height: 16),
                ],

                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: "البريد الإلكتروني",
                    labelStyle: const TextStyle(fontFamily: 'Cairo'),
                    prefixIcon: const Icon(Icons.email, color: AppColors.primaryGreen),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) => (value == null || !value.contains('@')) ? "يرجى إدخال بريد إلكتروني صحيح" : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: "كلمة المرور",
                    labelStyle: const TextStyle(fontFamily: 'Cairo'),
                    prefixIcon: const Icon(Icons.lock, color: AppColors.primaryGreen),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) => (value == null || value.length < 6) ? "كلمة المرور يجب ألا تقل عن 6 أحرف" : null,
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _isLoading ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          _isSignUp ? "إنشاء الحساب" : "تسجيل الدخول",
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                ),
                const SizedBox(height: 16),

                TextButton(
                  onPressed: () {
                    setState(() {
                      _isSignUp = !_isSignUp;
                    });
                  },
                  child: Text(
                    _isSignUp ? "تمتلك حساباً بالفعل؟ سجل دخولك" : "ليس لديك حساب؟ أنشئ حساباً الآن",
                    style: const TextStyle(fontFamily: 'Cairo', color: AppColors.golden),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
