// lib/features/community/presentation/message_search_screen.dart
//
// ✅ بحث نصي في رسائل المجموعة أو المحادثة الخاصة
// ✅ إبراز كلمة البحث في النتائج
// ✅ عرض اسم المُرسِل والوقت

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:sakina_app/features/community/community_constants.dart';
import 'package:sakina_app/features/community/services/community_service.dart';
import 'package:sakina_app/features/community/presentation/widgets/shared_widgets.dart';

class MessageSearchScreen extends StatefulWidget {
  /// colPath: 'groups/gid/messages' أو 'direct_chats/cid/messages'
  final String colPath;
  final String title;

  const MessageSearchScreen({
    super.key,
    required this.colPath,
    required this.title,
  });

  @override
  State<MessageSearchScreen> createState() => _MSSState();
}

class _MSSState extends State<MessageSearchScreen> {
  final _ctrl    = TextEditingController();
  List<QueryDocumentSnapshot> _results = [];
  bool   _loading = false;
  String _lastQ   = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim() == _lastQ) return;
    _lastQ = q.trim();
    if (_lastQ.isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _loading = true);
    final res = await CS.searchMessages(widget.colPath, _lastQ);
    if (mounted) setState(() { _results = res; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CC.bg,
      appBar: AppBar(
        backgroundColor: CC.white, elevation: 0,
        iconTheme: const IconThemeData(color: CC.textPrimary),
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            hintText: 'بحث في ${widget.title}...',
            hintStyle: const TextStyle(fontFamily: 'Cairo', color: CC.textMuted),
            border: InputBorder.none,
            suffixIcon: _ctrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, color: CC.textMuted),
                    onPressed: () {
                      _ctrl.clear();
                      _search('');
                    })
                : null,
          ),
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 15),
          onChanged: (v) {
            setState(() {});      // لإظهار زر الإغلاق
            Future.delayed(const Duration(milliseconds: 350), () {
              if (_ctrl.text == v) _search(v);
            });
          },
        ),
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_ctrl.text.trim().isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.search_rounded, size: 64, color: CC.divider),
          SizedBox(height: 12),
          Text('ابدأ بكتابة كلمة للبحث',
              style: TextStyle(fontFamily: 'Cairo',
                  fontSize: 15, color: CC.textMuted)),
        ]),
      );
    }

    if (_loading) {
      return ListView.builder(padding: const EdgeInsets.all(16),
          itemCount: 6,
          itemBuilder: (_, __) => const SkeletonCard(height: 72));
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.search_off_rounded, size: 56, color: CC.divider),
          const SizedBox(height: 12),
          Text('لا توجد نتائج لـ "${_ctrl.text.trim()}"',
              style: const TextStyle(fontFamily: 'Cairo',
                  fontSize: 14, color: CC.textMuted)),
        ]),
      );
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: CC.emeraldLight,
          child: Text('${_results.length} نتيجة',
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontFamily: 'Cairo', fontSize: 12,
                  color: CC.emeraldDark, fontWeight: FontWeight.w600)),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: _results.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (_, i) {
              final d       = _results[i].data() as Map<String, dynamic>;
              final text    = d['rawText'] ?? d['text'] ?? '';
              final name    = d['senderName'] as String? ?? '';
              final ts      = (d['sentAt'] as Timestamp?)?.toDate();
              final timeStr = ts != null
                  ? '${ts.day}/${ts.month}  '
                    '${ts.hour.toString().padLeft(2, '0')}:'
                    '${ts.minute.toString().padLeft(2, '0')}'
                  : '';

              return Container(
                decoration: BoxDecoration(
                  color: CC.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CC.divider),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      textDirection: TextDirection.rtl,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(timeStr,
                            style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 10, color: CC.textMuted)),
                        Text(name,
                            style: TextStyle(
                              fontFamily: 'Cairo', fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: CC.nameColor(name),
                            )),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _highlightText(text, _lastQ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _highlightText(String text, String query) {
    if (query.isEmpty) {
      return Text(text,
          textDirection: TextDirection.rtl,
          maxLines: 3, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontFamily: 'Cairo',
              fontSize: 13, color: CC.textPrimary));
    }
    final lower  = text.toLowerCase();
    final qLower = query.toLowerCase();
    final idx    = lower.indexOf(qLower);
    if (idx == -1) {
      return Text(text,
          textDirection: TextDirection.rtl,
          maxLines: 3, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontFamily: 'Cairo',
              fontSize: 13, color: CC.textPrimary));
    }

    return Text.rich(
      TextSpan(children: [
        if (idx > 0)
          TextSpan(text: text.substring(0, idx)),
        TextSpan(
          text: text.substring(idx, idx + query.length),
          style: const TextStyle(
              backgroundColor: Color(0xFFFFEB3B),
              fontWeight: FontWeight.bold,
              color: Colors.black),
        ),
        if (idx + query.length < text.length)
          TextSpan(text: text.substring(idx + query.length)),
      ]),
      textDirection: TextDirection.rtl,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontFamily: 'Cairo',
          fontSize: 13, color: CC.textPrimary),
    );
  }
}