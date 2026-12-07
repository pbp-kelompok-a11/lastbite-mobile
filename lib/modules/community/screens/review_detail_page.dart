import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_app_bar.dart';
import '../widgets/community_bottom_action.dart';
import '../widgets/community_post_card.dart';
import '../widgets/community_styles.dart';
import '../widgets/merchant_review_reply_sheet.dart';

class ReviewDetailPage extends StatefulWidget {
  const ReviewDetailPage({super.key, required this.reviewId});

  final int reviewId;

  @override
  State<ReviewDetailPage> createState() => _ReviewDetailPageState();
}

class _ReviewDetailPageState extends State<ReviewDetailPage> {
  late final CommunityApi _api;
  late Future<VerifiedReviewDetail> _detail;

  @override
  void initState() {
    super.initState();
    _api = CommunityApi(context.read<CookieRequest>());
    _detail = _api.fetchVerifiedReviewDetail(widget.reviewId);
  }

  Future<void> _openReply(VerifiedReviewDetail detail) async {
    final updated = await showModalBottomSheet<VerifiedReviewDetail>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: CommunityStyles.cream,
      builder: (_) => MerchantReviewReplySheet(
        detail: detail,
        onSubmit: (content) =>
            _api.saveMerchantReviewReply(widget.reviewId, content),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() {
      _detail = Future.value(updated);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CommunityStyles.cream,
      appBar: buildCommunityAppBar(context),
      drawer: const AppDrawer(currentId: 'community'),
      body: SafeArea(
        top: false,
        child: FutureBuilder<VerifiedReviewDetail>(
          future: _detail,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: CommunityStyles.ink,
                  semanticsLabel: 'Memuat detail ulasan',
                ),
              );
            }
            if (snapshot.data case final detail?) {
              return Column(
                children: [
                  Expanded(child: _ReviewContent(detail: detail)),
                  if (detail.canReply)
                    CommunityBottomAction(
                      label: detail.merchantReply == null
                          ? 'Balas ulasan'
                          : 'Edit balasan',
                      onPressed: () => _openReply(detail),
                    ),
                ],
              );
            }

            final missing = snapshot.error is VerifiedReviewNotFound;
            return Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.all(CommunityStyles.horizontalPadding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      missing
                          ? 'Ulasan terverifikasi tidak ditemukan.'
                          : 'Detail ulasan gagal dimuat.',
                      style: CommunityStyles.body,
                      textAlign: TextAlign.center,
                    ),
                    if (!missing)
                      TextButton(
                        onPressed: () => setState(() {
                          _detail =
                              _api.fetchVerifiedReviewDetail(widget.reviewId);
                        }),
                        child: const Text('Coba lagi'),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ReviewContent extends StatelessWidget {
  const _ReviewContent({required this.detail});

  final VerifiedReviewDetail detail;

  @override
  Widget build(BuildContext context) {
    final post = detail.post;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: CommunityStyles.maxWidth),
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: CommunityStyles.horizontalPadding,
            vertical: 20,
          ),
          children: [
            Semantics(
              header: true,
              child: Text(
                post.title,
                style: CommunityStyles.heading
                    .copyWith(fontSize: 32, height: 1.12),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ulasan terverifikasi · ${post.merchantName}',
              style:
                  CommunityStyles.body.copyWith(color: CommunityStyles.muted),
            ),
            const SizedBox(height: 14),
            CommunityPostCard.review(post, isDetail: true),
            if (detail.merchantReply case final reply?) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: CommunityStyles.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.merchantName,
                      style: CommunityStyles.body
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 5),
                    Text(reply, style: CommunityStyles.body),
                    const SizedBox(height: 5),
                    Text(
                      'Balasan Merchant',
                      style: CommunityStyles.body.copyWith(
                        color: CommunityStyles.action,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                style: TextButton.styleFrom(
                  foregroundColor: CommunityStyles.action,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: const Row(
                  children: [
                    Expanded(child: Text('Kembali ke Community')),
                    Icon(Icons.chevron_right, size: 18),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
