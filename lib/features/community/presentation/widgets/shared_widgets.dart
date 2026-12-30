// lib/features/community/presentation/widgets/shared_widgets.dart

import 'package:flutter/material.dart';
import 'package:sakina_app/features/community/community_constants.dart';

// ── Skeleton ────────────────────────────────────────
class SkeletonCard extends StatefulWidget {
  final double height;
  const SkeletonCard({super.key, this.height = 80});
  @override State<SkeletonCard> createState() => _SkState();
}
class _SkState extends State<SkeletonCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: .35, end: .75).animate(_c),
    child: Container(height: widget.height, margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: CC.divider,
            borderRadius: BorderRadius.circular(14))),
  );
}

// ── Smart Avatar ────────────────────────────────────
class Avatar extends StatelessWidget {
  final String name;
  final String? url;
  final double r;
  const Avatar({super.key, required this.name, this.url, this.r = 22});
  @override
  Widget build(BuildContext context) {
    final ok  = url != null && url!.startsWith('http');
    final ch  = name.trim().isNotEmpty ? name.trim()[0] : '?';
    return CircleAvatar(
      radius: r,
      backgroundColor: CC.emeraldLight,
      backgroundImage: ok ? NetworkImage(url!) : null,
      onBackgroundImageError: ok ? (_, __) {} : null,
      child: ok ? null : Text(ch, style: TextStyle(fontFamily: 'Cairo',
          fontSize: r * .72, fontWeight: FontWeight.bold, color: CC.emeraldDark)),
    );
  }
}

// ── Input Bar ───────────────────────────────────────
class ChatInputBar extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onImage;
  final VoidCallback? onVideo;
  final ValueChanged<String>? onChanged;
  final List<Widget>? extraActions; // تم إضافة هذا الحقل

  const ChatInputBar({
    super.key, 
    required this.ctrl, 
    required this.hint,
    required this.onSend, 
    required this.onImage,
    this.onVideo, 
    this.onChanged, 
    this.sending = false,
    this.extraActions, // تم إضافة هذا المعامل في الـ Constructor
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: const BoxDecoration(
          color: CC.white,
          border: Border(top: BorderSide(color: CC.divider)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          // زر الإرسال
          _CircleBtn(
            color: CC.emerald,
            onTap: sending ? null : onSend,
            child: sending
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 6),
          // صورة
          _IconBtn(icon: Icons.image_outlined, onTap: onImage),
          // فيديو
          if (onVideo != null)
            _IconBtn(icon: Icons.videocam_outlined, onTap: onVideo!),
          
          // --- إضافة الأزرار الإضافية هنا (مثل الاستطلاع والإعلان) ---
          if (extraActions != null) ...extraActions!,
          
          const SizedBox(width: 2),
          // حقل الكتابة
          Expanded(
            child: TextField(
              controller: ctrl,
              textDirection: TextDirection.rtl,
              maxLines: 5, minLines: 1,
              onChanged: onChanged,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(fontFamily: 'Cairo', color: CC.textMuted),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                filled: true, fillColor: CC.bg,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: CC.divider)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: CC.divider)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: CC.emerald, width: 1.5)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final Color color;
  final Widget child;
  final VoidCallback? onTap;
  const _CircleBtn({required this.color, required this.child, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(width: 44, height: 44,
        decoration: BoxDecoration(color: onTap == null
            ? CC.divider : color, shape: BoxShape.circle),
        child: Center(child: child)),
  );
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => IconButton(
    icon: Icon(icon, color: CC.textMuted, size: 24),
    onPressed: onTap, padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
  );
}

// ── Reply Preview ───────────────────────────────────
class ReplyBar extends StatelessWidget {
  final Map<String, dynamic> msg;
  final VoidCallback onCancel;
  const ReplyBar({super.key, required this.msg, required this.onCancel});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    color: CC.emeraldLight,
    child: Row(children: [
      GestureDetector(onTap: onCancel,
          child: const Icon(Icons.close, color: CC.textMuted, size: 20)),
      const SizedBox(width: 8),
      Container(width: 3, height: 38, color: CC.emerald,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min, children: [
        Text(msg['senderName'] ?? '',
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 12,
                fontWeight: FontWeight.bold, color: CC.emeraldDark)),
        Text(msg['text'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: CC.textMuted)),
      ])),
      const Icon(Icons.reply, color: CC.emerald, size: 18),
    ]),
  );
}

// ── Snackbars ───────────────────────────────────────
void snackOk(BuildContext ctx, String msg) {
  if (!ctx.mounted) return;
  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
    content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
    backgroundColor: CC.emerald, duration: const Duration(seconds: 2),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  ));
}

void snackErr(BuildContext ctx, String msg) {
  if (!ctx.mounted) return;
  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
    content: Text(msg, style: const TextStyle(fontFamily: 'Cairo')),
    backgroundColor: CC.red, duration: const Duration(seconds: 3),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  ));
}

// ── Confirm Dialog ──────────────────────────────────
Future<bool> confirm(BuildContext ctx, {
  required String title, required String body,
  required String action, Color color = CC.red,
}) async {
  final r = await showDialog<bool>(
    context: ctx,
    builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Text(title, textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
      content: Text(body, textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: 'Cairo', color: CC.textMuted)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false),
            child: const Text('إلغاء',
                style: TextStyle(fontFamily: 'Cairo', color: CC.textMuted))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
          onPressed: () => Navigator.pop(c, true),
          child: Text(action,
              style: const TextStyle(fontFamily: 'Cairo', color: Colors.white)),
        ),
      ],
    ),
  );
  return r ?? false;
}
