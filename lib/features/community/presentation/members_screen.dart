// lib/features/community/presentation/members_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:sakina_app/features/community/community_constants.dart';
import 'package:sakina_app/features/community/services/community_service.dart';
import 'package:sakina_app/features/community/presentation/widgets/shared_widgets.dart';

class MembersScreen extends StatelessWidget {
  final String groupId, groupName;
  final User   currentUser;
  final bool   isAdmin;

  const MembersScreen({
    super.key,
    required this.groupId, required this.groupName,
    required this.currentUser, required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CC.bg,
      appBar: AppBar(
        backgroundColor: CC.white, elevation: 0,
        iconTheme: const IconThemeData(color: CC.textPrimary),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('الأعضاء',
              style: TextStyle(fontFamily: 'Cairo', fontSize: 16,
                  fontWeight: FontWeight.bold, color: CC.textPrimary)),
          Text(groupName,
              style: const TextStyle(fontFamily: 'Cairo',
                  fontSize: 12, color: CC.textMuted)),
        ]),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('groups').doc(groupId).snapshots(),
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return ListView.builder(padding: const EdgeInsets.all(16),
                itemCount: 5, itemBuilder: (_, __) => const SkeletonCard(height: 68));
          }
          final d       = snap.data!.data() as Map<String, dynamic>? ?? {};
          final members = List<String>.from(d['members'] ?? []);
          final admins  = List<String>.from(d['admins']  ?? []);
          final names   = Map<String, String>.from(
              (d['membersNames'] as Map<String, dynamic>? ?? {})
                  .map((k, v) => MapEntry(k, v.toString())));

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: members.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (ctx, i) {
              final uid     = members[i];
              final isMe    = uid == currentUser.uid;
              final isAdm   = admins.contains(uid);
              final name    = isMe
                  ? (currentUser.displayName ?? 'أنت')
                  : (names[uid] ?? 'عضو');

              return Container(
                decoration: BoxDecoration(color: CC.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CC.divider)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 2),
                  leading: Avatar(name: name, r: 20),
                  title: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Row(children: [
                      Flexible(child: Text(name,
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isMe ? CC.emeraldDark : CC.textPrimary),
                          overflow: TextOverflow.ellipsis)),
                      if (isMe) _pill('أنت', CC.emeraldLight, CC.emeraldDark),
                      if (isAdm) _pill('مشرف', CC.goldLight, CC.gold),
                    ]),
                  ),
                  trailing: (isAdmin && !isMe)
                      ? IconButton(
                          icon: const Icon(Icons.more_vert, color: CC.textMuted, size: 20),
                          onPressed: () => _memberMenu(ctx, uid, name, isAdm))
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _pill(String t, Color bg, Color fg) => Container(
    margin: const EdgeInsets.only(right: 5),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
    child: Text(t, style: TextStyle(fontFamily: 'Cairo',
        fontSize: 9, color: fg, fontWeight: FontWeight.w600)),
  );

  void _memberMenu(BuildContext ctx, String uid, String name, bool isAdm) {
    showModalBottomSheet(
      context: ctx, backgroundColor: CC.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (bCtx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 12), CC.dragHandle(), const SizedBox(height: 8),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Text(name, style: const TextStyle(fontFamily: 'Cairo',
                fontSize: 16, fontWeight: FontWeight.bold))),
        const Divider(height: 1),

        if (!isAdm)
          ListTile(
            leading: Container(width: 36, height: 36,
                decoration: BoxDecoration(color: CC.goldLight,
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.star_outline, color: CC.gold, size: 20)),
            title: const Text('ترقية لمشرف',
                style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600, color: CC.gold)),
            onTap: () async {
              Navigator.pop(bCtx);
              try {
                await CS.promoteAdmin(groupId, uid);
                if (ctx.mounted) snackOk(ctx, 'تم ترقية $name ⭐');
              } catch (_) {
                if (ctx.mounted) snackErr(ctx, 'تعذّرت العملية');
              }
            },
          )
        else
          ListTile(
            leading: Container(width: 36, height: 36,
                decoration: BoxDecoration(color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.star, color: CC.textMuted, size: 20)),
            title: const Text('إزالة من المشرفين',
                style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
            onTap: () async {
              Navigator.pop(bCtx);
              await CS.demoteAdmin(groupId, uid);
            },
          ),

        ListTile(
          leading: Container(width: 36, height: 36,
              decoration: BoxDecoration(color: CC.red.withOpacity(.1),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.person_remove_outlined, color: CC.red, size: 20)),
          title: const Text('إزالة من المجموعة',
              style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600, color: CC.red)),
          onTap: () async {
            Navigator.pop(bCtx);
            final ok = await confirm(ctx,
                title: 'إزالة عضو',
                body: 'هل تريد إزالة "$name"؟',
                action: 'إزالة');
            if (!ok) return;
            try {
              await CS.removeMember(groupId, uid);
              if (ctx.mounted) snackOk(ctx, 'تم إزالة $name');
            } catch (_) {
              if (ctx.mounted) snackErr(ctx, 'تعذّرت الإزالة');
            }
          },
        ),
        const SizedBox(height: 16),
      ])),
    );
  }
}