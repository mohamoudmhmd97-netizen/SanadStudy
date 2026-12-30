// lib/features/community/presentation/group_chat_screen.dart
//
// ✅ رسائل real-time بـ StreamBuilder
// ✅ رسالة مثبتة (Pinned Message) كـ banner
// ✅ إعلان المجموعة كـ banner ملوّن
// ✅ إنشاء استطلاع (Poll)
// ✅ إرسال إعلان (Announcement) — المشرف فقط
// ✅ بحث في الرسائل
// ✅ إعادة توجيه الرسائل
// ✅ Pagination
// ✅ مؤشر الكتابة
// ✅ كتم الإشعارات

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakina_app/features/community/community_constants.dart';
import 'package:sakina_app/features/community/presentation/members_screen.dart';
import 'package:sakina_app/features/community/presentation/message_search_screen.dart';
import 'package:sakina_app/features/community/services/community_service.dart';
import 'package:sakina_app/features/community/presentation/widgets/message_bubble.dart';
import 'package:sakina_app/features/community/presentation/widgets/poll_widget.dart';
import 'package:sakina_app/features/community/presentation/widgets/shared_widgets.dart';

class GroupChatScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final User   currentUser;

  const GroupChatScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.currentUser,
  });

  @override
  State<GroupChatScreen> createState() => _GCSState();
}

class _GCSState extends State<GroupChatScreen> with WidgetsBindingObserver {
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();

  // ── State ──────────────────────────────────────────────────────────────
  Map<String, dynamic>? _replyTo;
  bool _isMuted  = false;
  bool _isAdmin  = false;
  bool _sending  = false;

  // Pagination
  static const _limit = 40;
  DocumentSnapshot? _oldest;
  bool _hasMore     = false;
  bool _loadingMore = false;

  // Streams
  StreamSubscription<QuerySnapshot>? _msgSub;
  late StreamSubscription<DocumentSnapshot> _groupSub;
  final List<DocumentSnapshot> _messages = [];

  // Pinned & Announcement
  Map<String, dynamic>? _pinnedMsg;
  String _announcement = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPrefs();
    _listenGroup();
    _initMessages();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _msgSub?.cancel();
    _groupSub.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    CS.setTyping(widget.groupId, false);
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────
  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _isMuted = p.getBool('mute_${widget.groupId}') ?? false);
    }
  }

  Future<void> _toggleMute() async {
    final p = await SharedPreferences.getInstance();
    setState(() => _isMuted = !_isMuted);
    await p.setBool('mute_${widget.groupId}', _isMuted);
    if (mounted) {
      snackOk(context, _isMuted ? '🔕 تم كتم الإشعارات' : '🔔 تم تفعيل الإشعارات');
    }
  }

  void _listenGroup() {
    _groupSub = FirebaseFirestore.instance
        .collection('groups')
        .doc(widget.groupId)
        .snapshots()
        .listen((s) {
      if (!mounted) return;
      final d      = s.data() ?? {};
      final admins = List<String>.from(d['admins'] ?? []);
      setState(() {
        _isAdmin      = admins.contains(widget.currentUser.uid);
        _pinnedMsg    = d['pinnedMessage'] as Map<String, dynamic>?;
        _announcement = (d['announcement'] ?? '') as String;
      });
    });
  }

  Future<void> _initMessages() async {
    final snap = await FirebaseFirestore.instance
        .collection('groups/${widget.groupId}/messages')
        .orderBy('sentAt', descending: true)
        .limit(_limit)
        .get();

    if (!mounted) return;
    setState(() {
      _messages.insertAll(0, snap.docs.reversed);
      if (snap.docs.isNotEmpty) _oldest = snap.docs.last;
      _hasMore = snap.docs.length == _limit;
    });
    _jumpBottom();

    final after = snap.docs.isNotEmpty
        ? snap.docs.first['sentAt'] as Timestamp?
        : Timestamp.now();

    _msgSub = FirebaseFirestore.instance
        .collection('groups/${widget.groupId}/messages')
        .orderBy('sentAt')
        .where('sentAt', isGreaterThan: after)
        .snapshots()
        .listen((s) {
      if (!mounted) return;
      for (final ch in s.docChanges) {
        if (ch.type == DocumentChangeType.added) {
          if (!_messages.any((m) => m.id == ch.doc.id)) {
            setState(() => _messages.add(ch.doc));
            _jumpBottom();
          }
        } else if (ch.type == DocumentChangeType.modified) {
          final i = _messages.indexWhere((m) => m.id == ch.doc.id);
          if (i != -1) setState(() => _messages[i] = ch.doc);
        } else if (ch.type == DocumentChangeType.removed) {
          setState(() => _messages.removeWhere((m) => m.id == ch.doc.id));
        }
      }
    });
  }

  Future<void> _loadMore() async {
    if (!_hasMore || _loadingMore || _oldest == null) return;
    setState(() => _loadingMore = true);

    final snap = await FirebaseFirestore.instance
        .collection('groups/${widget.groupId}/messages')
        .orderBy('sentAt', descending: true)
        .startAfterDocument(_oldest!)
        .limit(_limit)
        .get();

    if (!mounted) return;
    setState(() {
      _messages.insertAll(0, snap.docs.reversed);
      if (snap.docs.isNotEmpty) _oldest = snap.docs.last;
      _hasMore      = snap.docs.length == _limit;
      _loadingMore  = false;
    });
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.pixels < 120) _loadMore();
  }

  void _jumpBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut);
      }
    });
  }

  // ─── إرسال رسالة نصية ────────────────────────────────────────────────
  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _ctrl.clear();
    CS.setTyping(widget.groupId, false);
    final reply = _replyTo;
    setState(() => _replyTo = null);

    try {
      await CS.sendGroupMsg(
          gid: widget.groupId, text: text, replyTo: reply);
    } catch (e) {
      if (mounted) snackErr(context, 'تعذّر الإرسال: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ─── إرسال صورة ─────────────────────────────────────────────────────
  Future<void> _sendImage() async {
    final src  = await _pickSource();
    if (src == null) return;
    final file = await ImagePicker().pickImage(source: src, imageQuality: 75);
    if (file == null) return;
    if (mounted) snackOk(context, '⏳ جارٍ رفع الصورة...');
    try {
      final url = await CS.uploadFile(
          file.path, 'groups/${widget.groupId}/images');
      await CS.sendGroupMsg(
          gid: widget.groupId, text: '',
          imageUrl: url, replyTo: _replyTo);
      if (mounted) setState(() => _replyTo = null);
    } catch (e) {
      if (mounted) snackErr(context, 'فشل رفع الصورة: $e');
    }
  }

  // ─── إرسال فيديو ────────────────────────────────────────────────────
  Future<void> _sendVideo() async {
    final src  = await _pickSource();
    if (src == null) return;
    final file = await ImagePicker().pickVideo(
        source: src, maxDuration: const Duration(minutes: 5));
    if (file == null) return;
    if (mounted) snackOk(context, '⏳ جارٍ رفع الفيديو...');
    try {
      final url = await CS.uploadFile(
          file.path, 'groups/${widget.groupId}/videos');
      await CS.sendGroupMsg(
          gid: widget.groupId, text: '',
          videoUrl: url, replyTo: _replyTo);
      if (mounted) setState(() => _replyTo = null);
    } catch (e) {
      if (mounted) snackErr(context, 'فشل رفع الفيديو: $e');
    }
  }

  Future<ImageSource?> _pickSource() => showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: CC.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (_) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 12), CC.dragHandle(),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined, color: CC.emerald),
          title: const Text('من المعرض',
              style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
          onTap: () => Navigator.pop(context, ImageSource.gallery),
        ),
        ListTile(
          leading: const Icon(Icons.camera_alt_outlined, color: CC.emerald),
          title: const Text('الكاميرا',
              style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
          onTap: () => Navigator.pop(context, ImageSource.camera),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );

  // ─── إعادة توجيه رسالة ──────────────────────────────────────────────
  void _forwardMessage(Map<String, dynamic> msgData) {
    // يُفتح بوتوم شيت لاختيار مجموعة هدف
    // يمكن توسيعه لاحقاً بقائمة المحادثات
    showModalBottomSheet(
      context: context,
      backgroundColor: CC.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12), CC.dragHandle(),
          const SizedBox(height: 8),
          const Text('إعادة توجيه إلى',
              style: TextStyle(fontFamily: 'Cairo', fontSize: 16,
                  fontWeight: FontWeight.bold)),
          const Divider(height: 20),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('groups')
                .where('members',
                    arrayContains: widget.currentUser.uid)
                .limit(10)
                .snapshots(),
            builder: (_, snap) {
              final docs = snap.data?.docs ?? [];
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: docs
                    .where((d) => d.id != widget.groupId)
                    .map((d) {
                  final name = d['name'] as String? ?? '';
                  final emoji = d['iconEmoji'] as String? ?? '💬';
                  return ListTile(
                    leading: Text(emoji,
                        style: const TextStyle(fontSize: 24)),
                    title: Text(name,
                        style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w600)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      try {
                        await CS.forwardToGroup(
                            targetGid: d.id, originalData: msgData);
                        if (mounted) snackOk(context, 'تم الإرسال ✓');
                      } catch (_) {
                        if (mounted) snackErr(context, 'تعذّر الإرسال');
                      }
                    },
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CC.bg,
      appBar: _appBar(),
      body: Column(children: [
        // ── إعلان المجموعة ───────────────────
        if (_announcement.isNotEmpty) _announcementBanner(),

        // ── رسالة مثبتة ──────────────────────
        if (_pinnedMsg != null) _pinnedBanner(),

        Expanded(child: _msgList()),

        if (_replyTo != null)
          ReplyBar(
              msg: _replyTo!,
              onCancel: () => setState(() => _replyTo = null)),

        ChatInputBar(
          ctrl:      _ctrl,
          hint:      'اكتب رسالة...',
          sending:   _sending,
          onSend:    _send,
          onImage:   _sendImage,
          onVideo:   _sendVideo,
          onChanged: (v) => CS.setTyping(widget.groupId, v.isNotEmpty),
          extraActions: _isAdmin ? [
            // زر الاستطلاع
            IconButton(
              icon: const Icon(Icons.poll_outlined, color: CC.emerald, size: 22),
              onPressed: _showPollSheet,
              tooltip: 'استطلاع',
            ),
            // زر الإعلان
            IconButton(
              icon: const Icon(Icons.campaign_outlined, color: CC.gold, size: 22),
              onPressed: _showAnnouncementDialog,
              tooltip: 'إعلان',
            ),
          ] : null,
        ),
      ]),
    );
  }

  AppBar _appBar() => AppBar(
    backgroundColor: CC.white, elevation: 0,
    iconTheme: const IconThemeData(color: CC.textPrimary),
    title: GestureDetector(
      onTap: () => _showInfo(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.groupName,
            style: const TextStyle(
                fontFamily: 'Cairo', fontSize: 16,
                fontWeight: FontWeight.w700,
                color: CC.textPrimary)),
        // مؤشر الكتابة أو عدد الأعضاء
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('groups/${widget.groupId}/typing')
              .snapshots(),
          builder: (_, s) {
            final typers = (s.data?.docs ?? [])
                .where((d) =>
                    d.id != widget.currentUser.uid &&
                    (d['name'] as String? ?? '').isNotEmpty)
                .map((d) => d['name'] as String)
                .toList();
            if (typers.isNotEmpty) {
              return Text('${typers.join('، ')} يكتب...',
                  style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11, color: CC.emerald));
            }
            return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('groups')
                  .doc(widget.groupId)
                  .snapshots(),
              builder: (_, s) {
                final n = (s.data?.data() as Map?)?['membersCount'] ?? 0;
                return Text('$n عضو',
                    style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11, color: CC.textMuted));
              },
            );
          },
        ),
      ]),
    ),
    actions: [
      // بحث
      IconButton(
        icon: const Icon(Icons.search_rounded, color: CC.textPrimary),
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => MessageSearchScreen(
                      colPath: 'groups/${widget.groupId}/messages',
                      title:   widget.groupName,
                    ))),
      ),
      // كتم
      IconButton(
        icon: Icon(
            _isMuted
                ? Icons.notifications_off_outlined
                : Icons.notifications_outlined,
            color: CC.textPrimary),
        onPressed: _toggleMute,
      ),
      // أعضاء
      IconButton(
        icon: const Icon(Icons.people_outline, color: CC.textPrimary),
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => MembersScreen(
                      groupId:     widget.groupId,
                      groupName:   widget.groupName,
                      currentUser: widget.currentUser,
                      isAdmin:     _isAdmin,
                    ))),
      ),
      // المزيد
      IconButton(
        icon: const Icon(Icons.more_vert, color: CC.textPrimary),
        onPressed: () => _showMenu(),
      ),
    ],
  );

  // ── Banners ──────────────────────────────────────────────────────────

  Widget _announcementBanner() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    color: CC.goldLight,
    child: Row(
      textDirection: TextDirection.rtl,
      children: [
        const Text('📢', style: TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(_announcement,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: CC.gold)),
        ),
        if (_isAdmin)
          GestureDetector(
            onTap: () async {
              await CS.setAnnouncement(widget.groupId, '');
            },
            child: const Icon(Icons.close, size: 16, color: CC.gold),
          ),
      ],
    ),
  );

  Widget _pinnedBanner() {
    final pinned = _pinnedMsg!;
    return GestureDetector(
      onTap: () {
        // يمكن إضافة تمرير للرسالة لاحقاً
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: const BoxDecoration(
          color: CC.emeraldLight,
          border: Border(
              bottom: BorderSide(color: CC.emerald, width: .5)),
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            const Icon(Icons.push_pin_rounded,
                size: 14, color: CC.emerald),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                pinned['text'] ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    color: CC.emeraldDark),
              ),
            ),
            if (_isAdmin)
              GestureDetector(
                onTap: () => CS.pinMessage(widget.groupId, null),
                child: const Icon(Icons.close,
                    size: 14, color: CC.emeraldDark),
              ),
          ],
        ),
      ),
    );
  }

  // ── قائمة الرسائل ────────────────────────────────────────────────────
  Widget _msgList() {
    if (_messages.isEmpty) {
      return const Center(
          child: Text('لا توجد رسائل بعد — ابدأ المحادثة 👋',
              style: TextStyle(
                  fontFamily: 'Cairo', color: CC.textMuted)));
    }
    return Stack(children: [
      ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
        itemCount: _messages.length,
        itemBuilder: (_, i) {
          final d    = _messages[i].data() as Map<String, dynamic>;
          final isMe = d['senderId'] == widget.currentUser.uid;
          return MsgBubble(
            id:         _messages[i].id,
            colPath:    'groups/${widget.groupId}/messages',
            data:       d,
            isMe:       isMe,
            isAdmin:    _isAdmin,
            onReply:    (m) => setState(() => _replyTo = m),
            onForward:  (m) => _forwardMessage(m),
          );
        },
      ),
      if (_loadingMore)
        Positioned(
          top: 8, left: 0, right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                  color: CC.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(
                      color: Colors.black.withOpacity(.08),
                      blurRadius: 8)]),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(width: 12, height: 12,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: CC.emerald)),
                SizedBox(width: 8),
                Text('تحميل السابق...',
                    style: TextStyle(fontFamily: 'Cairo',
                        fontSize: 11, color: CC.textMuted)),
              ]),
            ),
          ),
        ),
    ]);
  }

  // ── نافذة إنشاء استطلاع ─────────────────────────────────────────────
  void _showPollSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: CC.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => CreatePollSheet(gid: widget.groupId),
    );
  }

  // ── نافذة الإعلان ────────────────────────────────────────────────────
  void _showAnnouncementDialog() {
    final ctrl = TextEditingController(text: _announcement);
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('📢 إعلان المجموعة',
            textDirection: TextDirection.rtl,
            style: TextStyle(
                fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          textDirection: TextDirection.rtl,
          maxLines: 4, minLines: 2,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'اكتب الإعلان...',
            hintStyle: const TextStyle(
                fontFamily: 'Cairo', color: CC.textMuted),
            filled: true, fillColor: CC.bg,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                    color: CC.emerald, width: 1.5)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('إلغاء',
                  style: TextStyle(
                      fontFamily: 'Cairo', color: CC.textMuted))),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: CC.emerald,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            onPressed: () async {
              Navigator.pop(c);
              final text = ctrl.text.trim();
              await CS.setAnnouncement(widget.groupId, text);
              if (text.isNotEmpty) {
                // إرسال رسالة إعلان في المحادثة أيضاً
                await CS.sendGroupMsg(
                    gid: widget.groupId,
                    text: text,
                    isAnnouncement: true);
              }
            },
            child: const Text('نشر',
                style: TextStyle(
                    fontFamily: 'Cairo', color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── قائمة خيارات المجموعة ────────────────────────────────────────────
  void _showMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: CC.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          CC.dragHandle(),
          const SizedBox(height: 8),
          if (_isAdmin) ...[
            _opt(Icons.edit_outlined, CC.emerald, 'تعديل المجموعة',
                () {}),
            _opt(Icons.share_outlined, CC.emerald, 'مشاركة كود الدعوة',
                () => _shareCode()),
            _opt(Icons.refresh_rounded, CC.emeraldDark,
                'تجديد كود الدعوة', () => _refreshCode()),
            _opt(Icons.delete_outline, CC.red, 'حذف المجموعة',
                () => _deleteGroup()),
          ] else ...[
            _opt(Icons.share_outlined, CC.emerald, 'مشاركة كود الدعوة',
                () => _shareCode()),
            _opt(Icons.exit_to_app_rounded, CC.orange, 'مغادرة المجموعة',
                () => _leaveGroup()),
          ],
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  Widget _opt(IconData icon, Color color, String label, VoidCallback fn) =>
      ListTile(
        leading: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
                color: color.withOpacity(.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20)),
        title: Text(label,
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color)),
        onTap: () {
          Navigator.pop(context);
          fn();
        },
      );

  Future<void> _leaveGroup() async {
    final ok = await confirm(context,
        title: 'مغادرة المجموعة',
        body: 'هل تريد مغادرة "${widget.groupName}"؟',
        action: 'مغادرة',
        color: CC.orange);
    if (!ok || !mounted) return;
    try {
      await CS.leaveGroup(widget.groupId);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) snackErr(context, 'تعذّرت المغادرة');
    }
  }

  Future<void> _deleteGroup() async {
    final ok = await confirm(context,
        title: 'حذف المجموعة',
        body: 'سيُحذف كل شيء نهائياً. هل أنت متأكد؟',
        action: 'حذف');
    if (!ok || !mounted) return;
    try {
      await CS.deleteGroup(widget.groupId);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) snackErr(context, 'تعذّر الحذف');
    }
  }

  Future<void> _shareCode() async {
    final doc = await FirebaseFirestore.instance
        .collection('groups')
        .doc(widget.groupId)
        .get();
    final code = (doc.data()?['inviteCode'] ?? '----') as String;
    await Share.share(
        '📖 انضم لمجموعة "${widget.groupName}" في تطبيق سكينة\nكود الدعوة: $code');
  }

  Future<void> _refreshCode() async {
    final ok = await confirm(context,
        title: 'تجديد كود الدعوة',
        body: 'الكود القديم لن يعمل بعد التجديد.',
        action: 'تجديد',
        color: CC.emerald);
    if (!ok || !mounted) return;
    try {
      final newCode = await CS.refreshInviteCode(widget.groupId);
      if (mounted) {
        await Clipboard.setData(ClipboardData(text: newCode));
        snackOk(context, 'كود جديد: $newCode (تم النسخ)');
      }
    } catch (_) {
      if (mounted) snackErr(context, 'تعذّر التجديد');
    }
  }

  void _showInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: CC.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('groups')
            .doc(widget.groupId)
            .snapshots(),
        builder: (_, s) {
          final d    = (s.data?.data() as Map<String, dynamic>?) ?? {};
          final code = (d['inviteCode'] ?? '----') as String;
          final msgCount = d['messageCount'] ?? 0;
          return DraggableScrollableSheet(
            initialChildSize: .6,
            maxChildSize: .9,
            minChildSize: .4,
            expand: false,
            builder: (_, c) => SingleChildScrollView(
              controller: c,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              child: Column(children: [
                CC.dragHandle(),
                const SizedBox(height: 16),
                Text(d['iconEmoji'] ?? '💬',
                    style: const TextStyle(fontSize: 56)),
                const SizedBox(height: 8),
                Text(d['name'] ?? '',
                    style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                if ((d['description'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(d['description'],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: CC.textMuted)),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _chip(Icons.people_outline,
                        '${d['membersCount'] ?? 0} عضو'),
                    _chip(Icons.category_outlined,
                        d['category'] ?? ''),
                    _chip(Icons.message_outlined,
                        '$msgCount رسالة'),
                  ],
                ),
                const SizedBox(height: 20),
                // كود الدعوة
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: CC.emeraldLight,
                      borderRadius: BorderRadius.circular(14)),
                  child: Column(children: [
                    const Text('كود الدعوة',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            color: CC.emeraldDark)),
                    const SizedBox(height: 6),
                    Text(code,
                        style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: CC.emeraldDark,
                            letterSpacing: 5)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _actionBtn(Icons.copy_rounded, 'نسخ', () {
                          Clipboard.setData(
                              ClipboardData(text: code));
                          snackOk(context, 'تم نسخ الكود ✓');
                        }),
                        const SizedBox(width: 10),
                        _actionBtn(Icons.share_outlined, 'مشاركة', () {
                          Share.share(
                              '📖 انضم لمجموعة "${d['name']}" في سكينة\nالكود: $code');
                        }),
                      ],
                    ),
                  ]),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _chip(IconData i, String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
        color: CC.emeraldLight, borderRadius: BorderRadius.circular(10)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(i, size: 13, color: CC.emeraldDark),
      const SizedBox(width: 4),
      Text(t,
          style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              color: CC.emeraldDark,
              fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _actionBtn(IconData i, String t, VoidCallback fn) =>
      GestureDetector(
        onTap: fn,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
              color: CC.emerald,
              borderRadius: BorderRadius.circular(10)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(t,
                style: const TextStyle(
                    fontFamily: 'Cairo',
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ]),
        ),
      );
}
