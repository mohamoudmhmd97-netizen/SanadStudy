// lib/features/community/presentation/widgets/poll_widget.dart
//
// ✅ عرض الاستطلاع مع شريط التقدم
// ✅ التصويت الفردي والمتعدد
// ✅ إغلاق الاستطلاع (المُرسِل/المشرف)
// ✅ عرض النتائج بعد التصويت

import 'package:flutter/material.dart';
import 'package:sakina_app/features/community/community_constants.dart';
import 'package:sakina_app/features/community/services/community_service.dart';

class PollWidget extends StatelessWidget {
  final String msgId;
  final String gid;
  final Map<String, dynamic> data;
  final bool isAdmin;

  const PollWidget({
    super.key,
    required this.msgId,
    required this.gid,
    required this.data,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final question  = data['pollQuestion'] as String? ?? '';
    final rawOpts   = (data['pollOptions'] as Map<String, dynamic>? ?? {});
    final closed    = data['pollClosed'] == true;
    final multiVote = data['pollMulti']  == true;

    // ترتيب الخيارات حسب المفتاح الرقمي
    final optKeys = rawOpts.keys.toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));

    int totalVotes = 0;
    final Map<String, List<String>> votesMap = {};
    for (final k in optKeys) {
      final v = List<String>.from(
          (rawOpts[k] as Map<String, dynamic>)['votes'] ?? []);
      votesMap[k] = v;
      totalVotes += v.length;
    }

    // هل صوّت المستخدم الحالي؟
    final myVotes = <String>{};
    for (final k in optKeys) {
      if (votesMap[k]!.contains(CS.me.uid)) myVotes.add(k);
    }
    final hasVoted = myVotes.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // ── رأس الاستطلاع ───────────────────────
          Row(
            textDirection: TextDirection.rtl,
            children: [
              const Text('📊', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  question,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: CC.textPrimary,
                  ),
                ),
              ),
              if (closed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: CC.red.withOpacity(.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'مغلق',
                    style: TextStyle(
                        fontFamily: 'Cairo', fontSize: 9, color: CC.red),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),
          const Divider(color: CC.divider, height: 1),
          const SizedBox(height: 10),

          // ── الخيارات ─────────────────────────────
          ...optKeys.map((k) {
            final optData = rawOpts[k] as Map<String, dynamic>;
            final text    = optData['text'] as String? ?? '';
            final votes   = votesMap[k]!;
            final count   = votes.length;
            final pct     = totalVotes > 0 ? count / totalVotes : 0.0;
            final isMine  = myVotes.contains(k);
            final canVote = !closed;

            return GestureDetector(
              onTap: canVote
                  ? () => CS.votePoll(
                      gid: gid,
                      msgId: msgId,
                      optionIndex: int.parse(k),
                      multiChoice: multiVote)
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isMine
                      ? CC.emeraldLight
                      : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isMine ? CC.emerald : CC.divider,
                    width: isMine ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        // دائرة الاختيار
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: multiVote
                                ? BoxShape.rectangle
                                : BoxShape.circle,
                            borderRadius: multiVote
                                ? BorderRadius.circular(4)
                                : null,
                            color: isMine ? CC.emerald : Colors.transparent,
                            border: Border.all(
                              color: isMine ? CC.emerald : CC.textMuted,
                              width: 1.5,
                            ),
                          ),
                          child: isMine
                              ? const Icon(Icons.check,
                                  size: 12, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            text,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              fontWeight: isMine
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                              color: isMine ? CC.emeraldDark : CC.textPrimary,
                            ),
                          ),
                        ),
                        if (hasVoted || closed)
                          Text(
                            '$count',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isMine ? CC.emerald : CC.textMuted,
                            ),
                          ),
                      ],
                    ),
                    if (hasVoted || closed) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 5,
                          backgroundColor: CC.divider,
                          valueColor: AlwaysStoppedAnimation(
                              isMine ? CC.emerald : CC.textMuted),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          '${(pct * 100).round()}%',
                          style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 10,
                              color: CC.textMuted),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 4),

          // ── ذيل الاستطلاع ───────────────────────
          Row(
            textDirection: TextDirection.rtl,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$totalVotes صوت',
                style: const TextStyle(
                    fontFamily: 'Cairo', fontSize: 11, color: CC.textMuted),
              ),
              if (!closed &&
                  (isAdmin || data['senderId'] == CS.me.uid))
                GestureDetector(
                  onTap: () => CS.closePoll(gid, msgId),
                  child: const Text(
                    'إغلاق الاستطلاع',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: CC.red,
                        fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── نافذة إنشاء الاستطلاع ────────────────────────────────────────────────
class CreatePollSheet extends StatefulWidget {
  final String gid;
  const CreatePollSheet({super.key, required this.gid});

  @override
  State<CreatePollSheet> createState() => _CreatePollSheetState();
}

class _CreatePollSheetState extends State<CreatePollSheet> {
  final _questionCtrl = TextEditingController();
  final List<TextEditingController> _optCtrls = [
    TextEditingController(),
    TextEditingController(),
  ];
  bool _multi = false;
  bool _busy  = false;

  @override
  void dispose() {
    _questionCtrl.dispose();
    for (final c in _optCtrls) c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final question = _questionCtrl.text.trim();
    if (question.isEmpty) return;
    final options = _optCtrls
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (options.length < 2) return;

    setState(() => _busy = true);
    try {
      await CS.createPoll(
        gid:         widget.gid,
        question:    question,
        options:     options,
        multiChoice: _multi,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // شريط السحب
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: CC.divider,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              '📊 إنشاء استطلاع',
              style: TextStyle(
                fontFamily: 'Cairo', fontSize: 17,
                fontWeight: FontWeight.bold, color: CC.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _questionCtrl,
            textDirection: TextDirection.rtl,
            decoration: CC.field('السؤال *', Icons.help_outline),
          ),
          const SizedBox(height: 12),

          // الخيارات
          ...List.generate(_optCtrls.length, (i) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              textDirection: TextDirection.rtl,
              children: [
                Expanded(
                  child: TextField(
                    controller: _optCtrls[i],
                    textDirection: TextDirection.rtl,
                    decoration: CC.field('الخيار ${i + 1}', Icons.circle_outlined),
                  ),
                ),
                if (_optCtrls.length > 2)
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: CC.red),
                    onPressed: () => setState(() {
                      _optCtrls[i].dispose();
                      _optCtrls.removeAt(i);
                    }),
                  ),
              ],
            ),
          )),

          if (_optCtrls.length < 6)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () =>
                    setState(() => _optCtrls.add(TextEditingController())),
                icon: const Icon(Icons.add, color: CC.emerald, size: 18),
                label: const Text('إضافة خيار',
                    style: TextStyle(fontFamily: 'Cairo', color: CC.emerald)),
              ),
            ),

          // تصويت متعدد
          Directionality(
            textDirection: TextDirection.rtl,
            child: SwitchListTile(
              value: _multi,
              onChanged: (v) => setState(() => _multi = v),
              title: const Text('السماح بأكثر من خيار',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 13)),
              activeColor: CC.emerald,
              contentPadding: EdgeInsets.zero,
            ),
          ),

          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: CC.emerald,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text(
                      'نشر الاستطلاع',
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}