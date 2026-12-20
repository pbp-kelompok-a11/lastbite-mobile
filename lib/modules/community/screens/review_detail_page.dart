import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_bottom_action.dart';
import '../widgets/community_post_card.dart';
import '../widgets/community_feedback.dart';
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
    // Simpan Future di sini supaya build ulang nggak memanggil API berkali-kali.
    _detail = _api.fetchVerifiedReviewDetail(widget.reviewId);
  }

  void _retry() {
    // FutureBuilder akan menunggu hasil request yang baru.
    setState(() {
      _detail = _api.fetchVerifiedReviewDetail(widget.reviewId);
    });
  }

  Future<void> _openReply(VerifiedReviewDetail detail) async {
    // Django mengirim detail ulasan yang sudah berisi balasan merchant.
    // Pakai hasilnya langsung supaya nggak perlu mengirim GET lagi.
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
    // Kalau halaman sudah ditutup atau Merchant batal membalas, abaikan hasilnya.
    if (!mounted || updated == null) return;
    setState(() {
      _detail = Future.value(updated);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CommunityStyles.cream,
      appBar: const AppHeader(title: 'Community'),
      drawer: const AppDrawer(currentId: 'community'),
      body: SafeArea(
        top: false,
        bottom: false,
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
            final detail = snapshot.data;
            if (detail != null) {
              return Column(
                children: [
                  Expanded(child: _ReviewContent(detail: detail)),
                  // Django menentukan siapa yang boleh membalas ulasan ini.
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
            return CommunityDetailError(
              message: missing
                  ? 'Ulasan terverifikasi tidak ditemukan.'
                  : 'Detail ulasan gagal dimuat.',
              onRetry: missing ? null : _retry,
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
    final food = detail.foodName;
    final pickupDate = detail.pickupDate;
    final reply = detail.merchantReply;
    final author = detail.merchantReplyAuthor;
    final updatedAt = detail.merchantReplyUpdatedAt;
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
            CommunityPostCard.review(
              post,
              isDetail: true,
              // Gabungkan nama makanan dan tanggal ambil kalau datanya tersedia.
              orderSummary: [
                if (food != null) food,
                if (pickupDate != null)
                  'Diambil ${formatCommunityDate(pickupDate)}',
              ].join(' · '),
            ),
            if (reply != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: CommunityStyles.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Balasan dari ${post.merchantName}',
                        style: CommunityStyles.body
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (author != null || updatedAt != null)
                      Text(
                        [
                          if (author != null) author,
                          if (updatedAt != null) formatCommunityDate(updatedAt),
                        ].join(' · '),
                        style: CommunityStyles.body.copyWith(
                          color: CommunityStyles.muted,
                          fontSize: 11,
                        ),
                      ),
                    const SizedBox(height: 5),
                    Text(reply, style: CommunityStyles.body),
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
