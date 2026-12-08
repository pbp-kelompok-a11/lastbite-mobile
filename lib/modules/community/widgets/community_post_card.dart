import 'package:flutter/material.dart';

import '../models/community_models.dart';
import 'community_styles.dart';

/// Kartu untuk kedua jenis posting Community.
class CommunityPostCard extends StatelessWidget {
  CommunityPostCard.foodHack(FoodHack post, {super.key, required this.onTap})
      : title = post.title,
        content = post.content,
        author = post.author,
        createdAt = post.createdAt,
        merchantName = null,
        rating = null,
        likeCount = post.upvoteCount,
        hasUpvoted = post.hasUpvoted,
        commentCount = post.commentCount,
        _isDetail = false;

  CommunityPostCard.review(
    VerifiedReview post, {
    super.key,
    this.onTap,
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
  final bool _isDetail;

  @override
  Widget build(BuildContext context) {
    final merchant = merchantName;
    final isReview = merchant != null;
    final localizations = MaterialLocalizations.of(context);
    final localDate = createdAt.toLocal();
    final monthDay = localizations.formatShortMonthDay(localDate);
    final date = _isDetail
        ? '$monthDay ${localizations.formatYear(localDate)}'
        : monthDay;
    final score = rating;
    final count = likeCount;
    return Padding(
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
                      isReview ? '✓ Verified Review' : 'Food Hack',
                      style: CommunityStyles.body.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: CommunityStyles.heading
                      .copyWith(fontSize: 23, height: 1.15),
                ),
                const SizedBox(height: 5),
                Text(
                  isReview && !_isDetail
                      ? '$author · $merchant · $date'
                      : '$author · $date',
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
                if (content.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(content, style: CommunityStyles.body),
                  ),
                if (count != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasUpvoted) ...[
                          const Icon(
                            Icons.favorite,
                            size: 13,
                            color: CommunityStyles.ink,
                            semanticLabel: 'Sudah disukai',
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            commentCount == null
                                ? '$count suka'
                                : '$count suka · $commentCount komentar',
                            style: CommunityStyles.body.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
  }
}
