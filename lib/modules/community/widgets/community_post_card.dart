import 'package:flutter/material.dart';

import '../models/community_models.dart';
import 'community_styles.dart';

/// Kartu feed baca-saja untuk kedua jenis posting Community.
class CommunityPostCard extends StatelessWidget {
  CommunityPostCard.foodHack(FoodHack post, {super.key, required this.onTap})
      : title = post.title,
        content = post.content,
        author = post.author,
        createdAt = post.createdAt,
        merchantName = null,
        rating = null,
        appreciationCount = post.upvoteCount,
        hasUpvoted = post.hasUpvoted,
        commentCount = post.commentCount;

  CommunityPostCard.review(VerifiedReview post, {super.key})
      : title = post.title,
        content = post.content,
        author = post.author,
        createdAt = post.createdAt,
        merchantName = post.merchantName,
        rating = post.rating,
        appreciationCount = null,
        hasUpvoted = false,
        commentCount = null,
        onTap = null;

  final String title;
  final String content;
  final String author;
  final DateTime createdAt;
  final String? merchantName;
  final int? rating;
  final int? appreciationCount;
  final bool hasUpvoted;
  final int? commentCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final merchant = merchantName;
    final isReview = merchant != null;
    final date = MaterialLocalizations.of(context).formatShortMonthDay(
      createdAt.toLocal(),
    );
    final score = rating;
    final count = appreciationCount;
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
                            Icons.arrow_upward,
                            size: 13,
                            color: CommunityStyles.ink,
                            semanticLabel: 'Sudah diapresiasi',
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            commentCount == null
                                ? '$count apresiasi'
                                : '$count apresiasi · $commentCount komentar',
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
