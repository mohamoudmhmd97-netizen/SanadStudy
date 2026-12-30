// lib/features/community/presentation/find_friends_screen.dart
//
// ✅ البحث عن مستخدمين برقم الهاتف
// ✅ التحقق الذكي من صيغة الرقم
// ✅ مؤشر تحميل أثناء البحث
// ✅ رسائل تنبيهية ذكية (SnackBars)
// ✅ إرسال طلب إضافة أو فتح محادثة مباشرة

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:sakina_app/core/utils/phone_utils.dart';
import 'package:sakina_app/features/community/community_constants.dart';
import 'package:sakina_app/features/community/presentation/direct_chat_screen.dart';
import 'package:sakina_app/features/community/services/community_service.dart';
import 'package:sakina_app/features/community/presentation/widgets/shared_widgets.dart';

class FindFriendsScreen extends StatefulWidget {
  const FindFriendsScreen({super.key});

  @override
  State<FindFriendsScreen> createState() => _FindFriendsScreenState();
}

class _FindFriendsScreenState extends State<FindFriendsScreen> {
  final _ctrl       = TextEditingController();
  final _formKey    = GlobalKey<FormState>();
  final _user       = FirebaseAuth.instance.currentUser;

  bool   _searching = false;
  bool   _sending   = false;

  // نتيجة البحث
  UserSearchResult? _found;
  // حالة العلاقة
  _RelationStatus   _relation = _RelationStatus.none;

  // ── التحقق من صيغة الرقم ─────────────────────────────
  String? _validatePhone(String? v) {
    if (v == null || v.trim().isEmpty) return 'أدخل رقم الهاتف';
    if (!PhoneUtils.isValidPhone(v)) {
      return 'صيغة الرقم غير صحيحة (مثال: +966501234567)';
    }
    return null;
  }

  // ── البحث ────────────────────────────────────────────
  Future<void> _search() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _searching = true;
      _found     = null;
      _relation  = _RelationStatus.none;
    });

    try {
      final phone   = PhoneUtils.normalizePhone(_ctrl.text);
      final result  = await CS.searchUserByPhone(phone);

      if (!mounted) return;

      if (result == null) {
        setState(() => _searching = false);
        snackErr(context, '😔 هذا الرقم غير مسجل في تطبيق سكينة');
        return;
      }

      // منع عرض نفس المستخدم الحالي
      if (result.uid == _user?.uid) {
        setState(() => _searching = false);
        snackErr(context, 'هذا رقمك أنت! ابحث عن صديق آخر 😄');
        return;
      }

      // تحقق من وجود محادثة أو طلب مسبق
      final status = await _checkRelation(result.uid);

      setState(() {
        _found     = result;
        _relation  = status;
        _searching = false;
      });

    } catch (e) {
      if (mounted) {
        setState(() => _searching = false);
        snackErr(context, 'حدث خطأ: $e');
      }
    }
  }

  /// تحقق من حالة العلاقة مع المستخدم المُعثور عليه
  Future<_RelationStatus> _checkRelation(String otherUid) async {
    if (_user == null) return _RelationStatus.none;

    // 1. هل توجد محادثة مباشرة بالفعل؟
    final ids    = [_user!.uid, otherUid]..sort();
    final chatId = ids.join('_');
    final chatDoc = await FirebaseFirestore.instance
        .collection('direct_chats').doc(chatId).get();
    if (chatDoc.exists) return _RelationStatus.alreadyConnected;

    // 2. هل يوجد طلب معلّق؟
    final req = await FirebaseFirestore.instance
        .collection('friend_requests')
        .where('from',   isEqualTo: _user!.uid)
        .where('to',     isEqualTo: otherUid)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();
    if (req.docs.isNotEmpty) return _RelationStatus.requestSent;

    return _RelationStatus.none;
  }

  // ── إرسال طلب إضافة ──────────────────────────────────
  Future<void> _sendRequest() async {
    if (_found == null) return;
    setState(() => _sending = true);
    try {
      await CS.sendFriendRequest(_found!.uid);
      if (!mounted) return;
      setState(() => _relation = _RelationStatus.requestSent);
      snackOk(context, '✅ تم إرسال طلب الإضافة إلى ${_found!.name}');
    } catch (e) {
      if (mounted) snackErr(context, '$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── فتح محادثة مباشرة ────────────────────────────────
  Future<void> _openChat() async {
    if (_found == null || _user == null) return;
    setState(() => _sending = true);
    try {
      final chatId = await CS.getOrCreateDM(_found!.uid, _found!.name);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => DirectChatScreen(
          chatId:    chatId,
          otherName: _found!.name,
          otherUid:  _found!.uid,
          currentUser: _user!,
        ),
      ));
    } catch (e) {
      if (mounted) snackErr(context, 'تعذّر فتح المحادثة');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CC.bg,
      appBar: AppBar(
        backgroundColor: CC.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: CC.textPrimary),
        centerTitle: true,
        title: const Text(
          'البحث عن أصدقاء',
          style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: CC.textPrimary),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── بانر توضيحي ──────────────────────────────
            _InfoBanner(),
            const SizedBox(height: 24),

            // ── حقل البحث ────────────────────────────────
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _ctrl,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    inputFormatters: [
                      // السماح بـ +، أرقام، مسافات، شرطات فقط
                      FilteringTextInputFormatter.allow(
                          RegExp(r'[\d\+\-\s]')),
                    ],
                    style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 18,
                        letterSpacing: 1.5),
                    decoration: InputDecoration(
                      hintText: '+966 5XX XXX XXXX',
                      hintStyle: const TextStyle(
                          color: CC.textMuted,
                          fontSize: 16,
                          letterSpacing: 1),
                      labelText: 'رقم الهاتف',
                      labelStyle: const TextStyle(
                          fontFamily: 'Cairo', color: CC.textMuted),
                      prefixIcon: const Icon(Icons.phone_outlined,
                          color: CC.emerald),
                      suffixIcon: _ctrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close,
                                  color: CC.textMuted, size: 20),
                              onPressed: () {
                                _ctrl.clear();
                                setState(() {
                                  _found    = null;
                                  _relation = _RelationStatus.none;
                                });
                              })
                          : null,
                      filled: true,
                      fillColor: CC.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: CC.divider)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: CC.divider)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                              color: CC.emerald, width: 1.8)),
                      errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                              color: CC.red, width: 1.5)),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: _validatePhone,
                  ),
                  const SizedBox(height: 14),

                  // ── زر البحث ──────────────────────────
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: CC.emerald,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _searching ? null : _search,
                      icon: _searching
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.2))
                          : const Icon(Icons.search_rounded,
                              color: Colors.white),
                      label: Text(
                        _searching ? 'جارٍ البحث...' : 'بحث',
                        style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ── نتيجة البحث ──────────────────────────────
            if (_found != null)
              _ResultCard(
                result:   _found!,
                relation: _relation,
                sending:  _sending,
                onSend:   _sendRequest,
                onChat:   _openChat,
              ),
          ],
        ),
      ),
    );
  }
}

// ─── بانر توضيحي ─────────────────────────────────────
class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CC.emeraldLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CC.emerald.withOpacity(.25)),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          const Icon(Icons.info_outline_rounded,
              color: CC.emeraldDark, size: 22),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'ابحث عن أصدقائك برقم هاتفهم المسجّل في التطبيق '
              'وأرسل لهم طلب إضافة للتواصل.',
              textDirection: TextDirection.rtl,
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: CC.emeraldDark,
                  height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── بطاقة نتيجة البحث ───────────────────────────────
class _ResultCard extends StatelessWidget {
  final UserSearchResult result;
  final _RelationStatus  relation;
  final bool             sending;
  final VoidCallback     onSend;
  final VoidCallback     onChat;

  const _ResultCard({
    required this.result,
    required this.relation,
    required this.sending,
    required this.onSend,
    required this.onChat,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: CC.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CC.divider),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.05),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        // ── صورة + اسم ────────────────────────────────
        Row(
          textDirection: TextDirection.rtl,
          children: [
            Avatar(name: result.name, url: result.photoUrl.isNotEmpty
                ? result.photoUrl : null, r: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    result.name,
                    style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: CC.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    textDirection: TextDirection.rtl,
                    children: [
                      const Icon(Icons.phone_outlined,
                          size: 13, color: CC.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        result.phone,
                        style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            color: CC.textMuted,
                            letterSpacing: .5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),
        const Divider(height: 1, color: CC.divider),
        const SizedBox(height: 16),

        // ── زر العمل بحسب الحالة ──────────────────────
        _buildActionButton(),
      ]),
    );
  }

  Widget _buildActionButton() {
    switch (relation) {

      // ── تواصل قائم → زر فتح المحادثة ───────────────
      case _RelationStatus.alreadyConnected:
        return SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: CC.emerald,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: sending ? null : onChat,
            icon: sending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.chat_bubble_outline_rounded,
                    color: Colors.white, size: 18),
            label: const Text(
              'فتح المحادثة',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
          ),
        );

      // ── طلب مرسل مسبقاً ─────────────────────────────
      case _RelationStatus.requestSent:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: CC.emeraldLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_outline,
                  color: CC.emeraldDark, size: 18),
              SizedBox(width: 8),
              Text(
                'تم إرسال طلب الإضافة ✓',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    color: CC.emeraldDark,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );

      // ── لا علاقة → أرسل طلب ─────────────────────────
      case _RelationStatus.none:
        return SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: CC.emerald,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: sending ? null : onSend,
            icon: sending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.person_add_outlined,
                    color: Colors.white, size: 18),
            label: const Text(
              'إرسال طلب إضافة',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
          ),
        );
    }
  }
}

// ── حالة العلاقة مع المستخدم ─────────────────────────
enum _RelationStatus {
  none,              // لا علاقة — أرسل طلب
  requestSent,       // طلب مرسل وينتظر
  alreadyConnected,  // محادثة موجودة بالفعل
}