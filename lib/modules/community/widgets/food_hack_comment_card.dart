import 'package:flutter/material.dart';

import '../models/community_models.dart';
import '../models/food_hack_comment.dart';
import 'community_badge.dart';
import 'community_edit_delete_menu.dart';
import 'community_styles.dart';

/// Kartu ini menampilkan satu komentar dan meneruskan aksi ke daftar komentar.
class FoodHackCommentCard extends StatelessWidget {
  const FoodHackCommentCard({
    super.key,
    required this.entry,
    required this.isPostAuthor,
    required this.canInteract,
    required this.canManage,
    this.confirmedLike,
    required this.onLike,
    required this.onReply,
    required this.onEdit,
    required this.onDelete,
  });

  final CommentEntry entry;
  final bool isPostAuthor;
  final bool canInteract;
  final bool canManage;
  final LikeStatus? confirmedLike;
  final VoidCallback? onLike;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final comment = entry.comment;
    // Pakai status suka terbaru yang sudah dikonfirmasi Django.
    final likeCount = confirmedLike?.count ?? comment.likeCount;
    final hasLiked = confirmedLike?.hasLiked ?? comment.hasLiked;
    final isReply = comment.parentId != null;
    final parent = comment.parentAuthor;
    // Ubah waktu dari Django sesuai zona waktu dan format jam di perangkat.
    final localTime = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(comment.createdAt.toLocal()),
      alwaysUse24HourFormat: true,
    );
    return Container(
      width: double.infinity,
      // Batasi indentasi sampai dua tingkat supaya teks balasan tetap muat.
      margin: EdgeInsetsDirectional.only(
          start: entry.depth.clamp(0, 2).toDouble() * 14),
      padding: EdgeInsetsDirectional.fromSTEB(isReply ? 10 : 0, 8, 0, 6),
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: isReply
              ? const BorderSide(color: CommunityStyles.line, width: 2)
              : BorderSide.none,
          bottom: const BorderSide(color: CommunityStyles.line),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                comment.author,
                style:
                    CommunityStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              if (comment.authorIsMerchant)
                const CommunityBadge('Merchant', color: CommunityStyles.pill),
              if (isPostAuthor)
                const CommunityBadge(
                  'Penulis Food Hack',
                  color: CommunityStyles.foodHack,
                ),
              Text(
                '${formatCommunityDate(comment.createdAt)} · $localTime',
                style: CommunityStyles.body
                    .copyWith(color: CommunityStyles.muted, fontSize: 11),
              ),
            ],
          ),
          if (parent != null)
            Text(
              'Membalas $parent',
              style:
                  CommunityStyles.body.copyWith(color: CommunityStyles.muted),
            ),
          const SizedBox(height: 4),
          Text(comment.content, style: CommunityStyles.body),
          if (canInteract)
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        toggled: hasLiked,
                        child: FilledButton.tonalIcon(
                          onPressed: onLike,
                          icon: Icon(
                            hasLiked ? Icons.favorite : Icons.favorite_border,
                            size: 14,
                          ),
                          label: Text('$likeCount suka'),
                        ),
                      ),
                      TextButton(
                          onPressed: onReply, child: const Text('Balas')),
                    ],
                  ),
                ),
                // Hanya penulis komentar yang mendapat menu edit dan hapus.
                if (canManage)
                  CommunityEditDeleteMenu(
                    tooltip: 'Opsi komentar',
                    onEdit: onEdit,
                    onDelete: onDelete,
                  ),
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('$likeCount suka', style: CommunityStyles.body),
            ),
        ],
      ),
    );
  }
}
