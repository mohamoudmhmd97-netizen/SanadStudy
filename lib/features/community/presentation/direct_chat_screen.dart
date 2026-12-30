// lib/features/community/presentation/direct_chat_screen.dart
//
// ✅ Real-time بـ StreamBuilder
// ✅ Pagination
// ✅ رفع صور وفيديو

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakina_app/features/community/community_constants.dart';
import 'package:sakina_app/features/community/services/community_service.dart';
import 'package:sakina_app/features/community/presentation/widgets/message_bubble.dart';
import 'package:sakina_app/features/community/presentation/widgets/shared_widgets.dart';

class DirectChatScreen extends StatefulWidget {
  final String chatId;
  final String otherName;
  final String otherUid;
  final String? otherPhotoUrl;
  final User   currentUser;

  const DirectChatScreen({
    super.key,
    required this.chatId,
    required this.otherName,
    required this.otherUid,
    required this.currentUser,
    this.otherPhotoUrl,
  });

  @override
  State<DirectChatScreen> createState() => _DCSState();
}

class _DCSState extends State<DirectChatScreen> {
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();

  Map<String, dynamic>? _replyTo;
  bool _isMuted   = false;
  bool _sending   = false;
  bool _hasMore   = false;
  bool _loadingMore = false;

  static const _limit = 40;
  DocumentSnapshot? _oldest;
  final List<DocumentSnapshot> _messages = [];
  StreamSubscription<QuerySnapshot>? _sub;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    CS.markRead(widget.chatId);
    _initMessages();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _isMuted = p.getBool('mute_${widget.chatId}') ?? false);
  }

  Future<void> _initMessages() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('direct_chats/${widget.chatId}/messages')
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

      _sub = FirebaseFirestore.instance
        .collection('direct_chats/${widget.chatId}/messages')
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
            // تصفير العداد عند كل رسالة جديدة
            CS.markRead(widget.chatId);
          }
        } else if (ch.type == DocumentChangeType.modified) {
          final i = _messages.indexWhere((m) => m.id == ch.doc.id);
          if (i != -1) setState(() => _messages[i] = ch.doc);
        }
      }
    }, onError: (Object error, StackTrace stack) {
      if (mounted) snackErr(context, 'تعذر تحديث الرسائل. تحقق من الاتصال والصلاحيات.');
    });
    } catch (e) {
      if (mounted) snackErr(context, 'تعذر تحميل المحادثة. حاول مجددًا.');
    }
  }

  Future<void> _loadMore() async {
    if (!_hasMore || _loadingMore || _oldest == null) return;
    setState(() => _loadingMore = true);
    final snap = await FirebaseFirestore.instance
        .collection('direct_chats/${widget.chatId}/messages')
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
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _ctrl.clear();
    final reply = _replyTo;
    setState(() => _replyTo = null);
    try {
      await CS.sendDM(chatId: widget.chatId, otherUid: widget.otherUid,
          text: text, replyTo: reply);
    } catch (_) {
      if (mounted) snackErr(context, 'تعذّر الإرسال');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendImage() async {
    final src  = await _pickSource();
    if (src == null) return;
    final file = await ImagePicker().pickImage(source: src, imageQuality: 75);
    if (file == null) return;
    if (mounted) snackOk(context, '⏳ جارٍ رفع الصورة...');
    try {
      final url = await CS.uploadFile(file.path, 'dm/${widget.chatId}/images');
      await CS.sendDM(chatId: widget.chatId, otherUid: widget.otherUid,
          text: '', imageUrl: url);
    } catch (_) {
      if (mounted) snackErr(context, 'فشل رفع الصورة');
    }
  }

  Future<void> _sendVideo() async {
    final src  = await _pickSource();
    if (src == null) return;
    final file = await ImagePicker().pickVideo(source: src,
        maxDuration: const Duration(minutes: 5));
    if (file == null) return;
    if (mounted) snackOk(context, '⏳ جارٍ رفع الفيديو...');
    try {
      final url = await CS.uploadFile(file.path, 'dm/${widget.chatId}/videos');
      await CS.sendDM(chatId: widget.chatId, otherUid: widget.otherUid,
          text: '', videoUrl: url);
    } catch (_) {
      if (mounted) snackErr(context, 'فشل رفع الفيديو');
    }
  }

  Future<ImageSource?> _pickSource() => showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: CC.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(height: 12), CC.dragHandle(),
      ListTile(
        leading: const Icon(Icons.photo_library_outlined, color: CC.emerald),
        title: const Text('من المعرض', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
        onTap: () => Navigator.pop(context, ImageSource.gallery),
      ),
      ListTile(
        leading: const Icon(Icons.camera_alt_outlined, color: CC.emerald),
        title: const Text('الكاميرا', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
        onTap: () => Navigator.pop(context, ImageSource.camera),
      ),
      const SizedBox(height: 8),
    ])),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CC.bg,
      appBar: AppBar(
        backgroundColor: CC.white, elevation: 0,
        iconTheme: const IconThemeData(color: CC.textPrimary),
        title: Row(children: [
          Avatar(name: widget.otherName, url: widget.otherPhotoUrl, r: 18),
          const SizedBox(width: 10),
          Text(widget.otherName,
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 16,
                  fontWeight: FontWeight.w700, color: CC.textPrimary)),
        ]),
        actions: [
          IconButton(
            icon: Icon(_isMuted
                ? Icons.notifications_off_outlined
                : Icons.notifications_outlined, color: CC.textPrimary),
            onPressed: () async {
              final p = await SharedPreferences.getInstance();
              setState(() => _isMuted = !_isMuted);
              p.setBool('mute_${widget.chatId}', _isMuted);
              if (mounted) snackOk(context, _isMuted ? '🔕 كتم' : '🔔 تفعيل');
            },
          ),
        ],
      ),
      body: Column(children: [
        Expanded(child: _buildList()),
        if (_replyTo != null)
          ReplyBar(msg: _replyTo!, onCancel: () => setState(() => _replyTo = null)),
        ChatInputBar(
          ctrl:    _ctrl, hint: 'رسالة خاصة...',
          sending: _sending, onSend: _send,
          onImage: _sendImage, onVideo: _sendVideo,
        ),
      ]),
    );
  }

  Widget _buildList() {
    if (_messages.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Avatar(name: widget.otherName, url: widget.otherPhotoUrl, r: 38),
        const SizedBox(height: 12),
        Text(widget.otherName, style: const TextStyle(fontFamily: 'Cairo',
            fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('ابدأ المحادثة 👋', style: TextStyle(fontFamily: 'Cairo',
            fontSize: 13, color: CC.textMuted)),
      ]));
    }

    return Stack(children: [
      ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
        itemCount: _messages.length,
        itemBuilder: (_, i) {
          final d   = _messages[i].data() as Map<String, dynamic>;
          final isMe = d['senderId'] == widget.currentUser.uid;
          return MsgBubble(
            id:      _messages[i].id,
            colPath: 'direct_chats/${widget.chatId}/messages',
            data:    d, isMe: isMe, isAdmin: false,
            onReply: (m) => setState(() => _replyTo = m),
          );
        },
      ),
      if (_loadingMore)
        Positioned(top: 8, left: 0, right: 0,
          child: Center(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: CC.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(.06), blurRadius: 6)]),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(width: 12, height: 12, child: CircularProgressIndicator(
                  strokeWidth: 2, color: CC.emerald)),
              SizedBox(width: 8),
              Text('تحميل السابق...', style: TextStyle(fontFamily: 'Cairo',
                  fontSize: 11, color: CC.textMuted)),
            ]),
          )),
        ),
    ]);
  }
}
