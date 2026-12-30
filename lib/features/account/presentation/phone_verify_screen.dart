// lib/features/account/presentation/phone_verify_screen.dart
//
// ✅ إرسال كود OTP عبر Firebase Phone Auth لرقم مصري
// ✅ التحقق من الكود وربطه بالحساب الحالي (linkWithCredential)
// ✅ تحديث phoneVerified في Firestore بعد النجاح
// ✅ زر "تخطي الآن" — التحقق اختياري ولا يمنع استخدام التطبيق

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sakina_app/app/theme/app_theme.dart';
import 'package:sakina_app/app/app_router.dart';

class PhoneVerifyScreen extends StatefulWidget {
  /// رقم الهاتف بصيغة دولية موحّدة (+20XXXXXXXXXX) — مُمرَّر من شاشة التسجيل
  final String phoneNumber;

  const PhoneVerifyScreen({super.key, required this.phoneNumber});

  @override
  State<PhoneVerifyScreen> createState() => _PhoneVerifyScreenState();
}

class _PhoneVerifyScreenState extends State<PhoneVerifyScreen> {
  final _auth     = FirebaseAuth.instance;
  final _codeCtrl = TextEditingController();

  String? _verificationId;
  bool    _sending      = true;   // جارٍ إرسال الكود لأول مرة
  bool    _verifying    = false;  // جارٍ التحقق من الكود المُدخل
  bool    _resending    = false;
  int     _secondsLeft  = 60;
  Timer?  _timer;

  @override
  void initState() {
    super.initState();
    _sendCode();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startTimer() {
    _secondsLeft = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft == 0) {
        t.cancel();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  // ── إرسال الكود ──────────────────────────────────────
  Future<void> _sendCode() async {
    setState(() => _sending = true);

    await _auth.verifyPhoneNumber(
      phoneNumber: widget.phoneNumber,
      timeout: const Duration(seconds: 60),

      // ✅ بعض الأجهزة Android تتحقق تلقائياً بدون كتابة الكود
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _linkAndFinish(credential);
      },

      verificationFailed: (FirebaseAuthException e) {
        if (!mounted) return;
        setState(() => _sending = false);
        String msg = 'تعذّر إرسال الكود، حاول لاحقاً';
        if (e.code == 'invalid-phone-number') {
          msg = 'رقم الهاتف غير صحيح';
        } else if (e.code == 'too-many-requests') {
          msg = 'محاولات كثيرة، انتظر قليلاً ثم أعد المحاولة';
        }
        _showSnack(msg, isError: true);
      },

      codeSent: (String verificationId, int? resendToken) {
        if (!mounted) return;
        setState(() {
          _verificationId = verificationId;
          _sending = false;
        });
        _startTimer();
        _showSnack('📩 تم إرسال الكود إلى ${widget.phoneNumber}');
      },

      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
      },
    );
  }

  // ── التحقق من الكود المُدخل يدوياً ───────────────────
  Future<void> _verifyCode() async {
    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      _showSnack('أدخل الكود المكوّن من 6 أرقام', isError: true);
      return;
    }
    if (_verificationId == null) {
      _showSnack('انتظر حتى يصل الكود أولاً', isError: true);
      return;
    }

    setState(() => _verifying = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );
      await _linkAndFinish(credential);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _verifying = false);
      String msg = 'حدث خطأ، حاول مجدداً';
      if (e.code == 'invalid-verification-code') {
        msg = 'الكود غير صحيح، تأكد وأعد المحاولة';
      } else if (e.code == 'session-expired') {
        msg = 'انتهت صلاحية الكود، اطلب كوداً جديداً';
      } else if (e.code == 'credential-already-in-use') {
        msg = 'هذا الرقم مرتبط بحساب آخر بالفعل';
      }
      _showSnack(msg, isError: true);
    }
  }

  // ── ربط رقم الهاتف بالحساب الحالي + تحديث Firestore ──
  Future<void> _linkAndFinish(PhoneAuthCredential credential) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'لا يوجد مستخدم مسجّل دخوله';

      // ربط رقم الهاتف بحساب البريد الحالي (لا يُنشئ حساباً جديداً)
      await user.linkWithCredential(credential);

      // تحديث حالة التحقق في Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'phoneNumber':   widget.phoneNumber,
        'phoneVerified': true,
        'phoneVerifiedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      _showSnack('✅ تم تأكيد رقم هاتفك بنجاح');

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _verifying = false);
      // لو الرقم مرتبط بحساب آخر، أو الجلسة منتهية
      String msg = 'تعذّر تأكيد الرقم';
      if (e.code == 'credential-already-in-use') {
        msg = 'هذا الرقم مستخدم في حساب آخر بالفعل';
      } else if (e.code == 'provider-already-linked') {
        // الرقم مربوط بالفعل، تابع للصفحة الرئيسية مباشرة
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeShell()),
          );
        }
        return;
      }
      _showSnack(msg, isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _verifying = false);
      _showSnack('حدث خطأ: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
      backgroundColor: isError ? Colors.redAccent : AppColors.primaryGreen,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ── تخطي التحقق (اختياري) ────────────────────────────
  void _skip() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.primaryGreen,
        actions: [
          TextButton(
            onPressed: _skip,
            child: const Text(
              'تخطي',
              style: TextStyle(fontFamily: 'Cairo', color: Colors.grey),
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.sms_outlined,
                  size: 64, color: AppColors.primaryGreen),
              const SizedBox(height: 16),
              const Text(
                'تأكيد رقم الهاتف',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'تم إرسال كود مكوّن من 6 أرقام إلى\n${widget.phoneNumber}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Cairo', fontSize: 14, color: Colors.grey, height: 1.6),
              ),
              const SizedBox(height: 32),

              if (_sending)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                        color: AppColors.primaryGreen),
                  ),
                )
              else ...[
                // ── حقل إدخال الكود ─────────────────────
                TextField(
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 10),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '------',
                    hintStyle: const TextStyle(
                        color: Colors.grey, letterSpacing: 10, fontSize: 22),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppColors.primaryGreen, width: 1.8)),
                  ),
                ),
                const SizedBox(height: 20),

                // ── زر التحقق ────────────────────────────
                ElevatedButton(
                  onPressed: _verifying ? null : _verifyCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _verifying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text(
                          'تأكيد الرقم',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                ),
                const SizedBox(height: 16),

                // ── إعادة الإرسال ────────────────────────
                Center(
                  child: _secondsLeft > 0
                      ? Text(
                          'يمكنك إعادة الإرسال خلال $_secondsLeft ثانية',
                          style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              color: Colors.grey),
                        )
                      : TextButton(
                          onPressed: _resending
                              ? null
                              : () async {
                                  setState(() => _resending = true);
                                  await _sendCode();
                                  if (mounted) {
                                    setState(() => _resending = false);
                                  }
                                },
                          child: Text(
                            _resending ? 'جارٍ الإرسال...' : 'إعادة إرسال الكود',
                            style: const TextStyle(
                                fontFamily: 'Cairo',
                                color: AppColors.golden,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}