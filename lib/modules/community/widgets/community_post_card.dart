import 'package:flutter/material.dart';

import '../models/community_models.dart';
import 'community_badge.dart';
import 'community_styles.dart';

/// Kartu yang sama bisa menampilkan Food Hack atau ulasan.
class CommunityPostCard extends StatelessWidget {
  const CommunityPostCard.foodHack(
    FoodHack post, {
    super.key,
    required this.onTap,
    this.onLike,
    this.onComments,
  })  : _post = post,
        orderSummary = '',
        _isDetail = false;

  const CommunityPostCard.review(
    VerifiedReview post, {
    super.key,
    this.onTap,
    this.orderSummary = '',
    bool isDetail = false,
  })  : _post = post,
        onLike = null,
        onComments = null,
        _isDetail = isDetail;

  // Kartu cukup menampilkan data.
  // Halaman menentukan aksi tiap tombol lewat callback.
  // Misalnya, tombol komentar langsung membuka bagian komentar di halaman detail.
  final CommunityPost _post;
  final VoidCallback? onTap;
  final VoidCallback? onLike;
  final VoidCallback? onComments;
  final String orderSummary;
  final bool _isDetail;

  @override
  Widget build(BuildContext context) {
    final post = _post;
    final isReview = post is VerifiedReview;
    final date = formatCommunityDate(post.createdAt, includeYear: _isDetail);
    final score = isReview ? post.rating : null;
    final comments = post is FoodHack ? post.commentCount : null;
    // Nama toko ikut ditampilkan khusus untuk ulasan.
    final byline = isReview
        ? '${post.author} · ${post.merchantName} · $date'
        : '${post.author} · $date';
    final card = Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: CommunityStyles.cardRadius,
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: CommunityStyles.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    CommunityBadge(
                      isReview ? '✓ Ulasan terverifikasi' : 'Food Hack',
                      color: isReview
                          ? CommunityStyles.review
                          : CommunityStyles.foodHack,
                    ),
                    if (post is FoodHack && post.authorIsMerchant)
                      const CommunityBadge('Merchant',
                          color: CommunityStyles.pill),
                  ],
                ),
                const SizedBox(height: 8),
                Semantics(
                  header: _isDetail,
                  child: Text(
                    post.title,
                    style: CommunityStyles.heading
                        .copyWith(fontSize: _isDetail ? 32 : 23, height: 1.15),
                    // Batasi judul di feed sampai tiga baris.
                    // Di detail tampilkan semuanya.
                    maxLines: _isDetail ? null : 3,
                    overflow: _isDetail ? null : TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  byline,
                  style: CommunityStyles.body.copyWith(
                    color: CommunityStyles.muted,
                    fontSize: 11,
                  ),
                ),
                // Kalau rating belum ada, jangan tampilkan lima bintang kosong.
                if (score != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Semantics(
                      container: true,
                      label: '$score dari 5 bintang',
                      child: Wrap(
                        children: [
                          for (var star = 1; star <= 5; star++)
                            Icon(
                              star <= score
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 16,
                              color: CommunityStyles.rating,
                            ),
                        ],
                      ),
                    ),
                  ),
                if (orderSummary.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      orderSummary,
                      style: CommunityStyles.body.copyWith(
                        color: CommunityStyles.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                if (post.content.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      post.content,
                      style: CommunityStyles.body,
                      maxLines: _isDetail ? null : 3,
                      overflow: _isDetail ? null : TextOverflow.ellipsis,
                    ),
                  ),
                if (post is FoodHack)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 6,
                      children: [
                        TextButton.icon(
                          onPressed: onLike,
                          style: post.hasUpvoted
                              ? TextButton.styleFrom(
                                  backgroundColor: CommunityStyles.pill,
                                  foregroundColor: CommunityStyles.ink,
                                )
                              : null,
                          icon: Icon(
                            post.hasUpvoted
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 16,
                            semanticLabel:
                                post.hasUpvoted ? 'Sudah disukai' : null,
                          ),
                          label: Text('${post.upvoteCount} suka'),
                        ),
                        // Angka 0 tetap ditampilkan.
                        // Kalau datanya null, sembunyikan tombol komentar.
                        if (comments != null)
                          TextButton.icon(
                            onPressed: onComments,
                            icon:
                                const Icon(Icons.chat_bubble_outline, size: 16),
                            label: Text('$comments komentar'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(button: onTap == null ? null : true, child: card);
  }
}
