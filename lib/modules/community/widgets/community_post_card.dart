import 'package:flutter/material.dart';

import '../models/community_models.dart';
import 'community_styles.dart';

/// Kartu untuk kedua jenis posting Community.
class CommunityPostCard extends StatelessWidget {
  CommunityPostCard.foodHack(
    FoodHack post, {
    super.key,
    required this.onTap,
    this.onLike,
    this.onComments,
  })  : title = post.title,
        content = post.content,
        author = post.author,
        createdAt = post.createdAt,
        merchantName = null,
        rating = null,
        likeCount = post.upvoteCount,
        hasUpvoted = post.hasUpvoted,
        commentCount = post.commentCount,
        orderSummary = '',
        _isDetail = false;

  CommunityPostCard.review(
    VerifiedReview post, {
    super.key,
    this.onTap,
    this.orderSummary = '',
    bool isDetail = false,
  })  : title = post.title,
        content = post.content,
        author = post.author,
        createdAt = post.createdAt,
        merchantName = post.merchantName,
        rating = post.rating,
        likeCount = null,
        hasUpvoted = false,
        commentCount = null,
        onLike = null,
        onComments = null,
        _isDetail = isDetail;

  final String title;
  final String content;
  final String author;
  final DateTime createdAt;
  final String? merchantName;
  final int? rating;
  final int? likeCount;
  final bool hasUpvoted;
  final int? commentCount;
  final VoidCallback? onTap;
  final VoidCallback? onLike;
  final VoidCallback? onComments;
  final String orderSummary;
  final bool _isDetail;

  @override
  Widget build(BuildContext context) {
    final merchant = merchantName;
    final isReview = merchant != null;
    final date = formatCommunityDate(createdAt, includeYear: _isDetail);
    final score = rating;
    final count = likeCount;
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
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: isReview
                        ? CommunityStyles.review
                        : CommunityStyles.foodHack,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    child: Text(
                      isReview ? '✓ Ulasan terverifikasi' : 'Food Hack',
                      style: CommunityStyles.body.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Semantics(
                  header: _isDetail,
                  child: Text(
                    title,
                    style: CommunityStyles.heading
                        .copyWith(fontSize: _isDetail ? 32 : 23, height: 1.15),
                    maxLines: _isDetail ? null : 3,
                    overflow: _isDetail ? null : TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isReview ? '$author · $merchant · $date' : '$author · $date',
                  style: CommunityStyles.body.copyWith(
                    color: CommunityStyles.muted,
                    fontSize: 11,
                  ),
                ),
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
                if (content.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      content,
                      style: CommunityStyles.body,
                      maxLines: _isDetail ? null : 3,
                      overflow: _isDetail ? null : TextOverflow.ellipsis,
                    ),
                  ),
                if (count != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 6,
                      children: [
                        TextButton.icon(
                          onPressed: onLike,
                          style: hasUpvoted
                              ? TextButton.styleFrom(
                                  backgroundColor: CommunityStyles.pill,
                                  foregroundColor: CommunityStyles.ink,
                                )
                              : null,
                          icon: Icon(
                            hasUpvoted ? Icons.favorite : Icons.favorite_border,
                            size: 16,
                            semanticLabel: hasUpvoted ? 'Sudah disukai' : null,
                          ),
                          label: Text('$count suka'),
                        ),
                        if (commentCount case final comments?)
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
