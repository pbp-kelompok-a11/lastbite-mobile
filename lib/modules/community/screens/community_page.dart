import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../../../widgets/app_drawer.dart';
import '../models/community_feed.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_app_bar.dart';
import '../widgets/community_bottom_action.dart';
import '../widgets/community_feed_controls.dart';
import '../widgets/community_post_card.dart';
import '../widgets/community_styles.dart';
import 'food_hack_detail_page.dart';
import 'food_hack_form_page.dart';
import 'review_detail_page.dart';
import 'review_form_page.dart';

/// Menampilkan Food Hack dan ulasan terverifikasi pada halaman Community.
class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  late final CommunityApi _api;
  late Future<CommunityFeedPage> _feed;
  CommunityFeedFilters _filters = const CommunityFeedFilters();
  Timer? _searchDebounce;
  int _requestedPage = 1;

  @override
  void initState() {
    super.initState();
    _api = CommunityApi(context.read<CookieRequest>());
    // Simpan Future agar rebuild memakai hasil dari permintaan yang sama.
    _feed = _fetchPage(_filters, 1);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<CommunityFeedPage> _fetchPage(CommunityFeedFilters filters, int page) {
    return _api.fetchFeed(
      filters: filters,
      search: _searchController.text.trim(),
      page: page,
    );
  }

  void _scheduleSearch(String _) {
    _searchDebounce?.cancel();
    // Tunggu pengguna berhenti mengetik sebelum meminta halaman pertama.
    setState(() {
      _searchDebounce = Timer(
        const Duration(milliseconds: 300),
        () => _loadPage(1),
      );
    });
  }

  Future<void> _loadPage(
    int page, {
    CommunityFeedFilters? filters,
    bool scrollToTop = false,
  }) async {
    _searchDebounce?.cancel();
    final nextFilters = filters ?? _filters;
    final result = _fetchPage(nextFilters, page);
    setState(() {
      _requestedPage = page;
      _filters = nextFilters;
      // FutureBuilder mengabaikan hasil permintaan yang sudah digantikan.
      _feed = result;
    });
    if (scrollToTop && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    try {
      await result;
    } catch (_) {
      // FutureBuilder menerima kegagalan dari Future yang sama. Selesaikan
      // callback ini agar indikator muat ulang bisa berhenti.
    }
  }

  void _openFoodHackDetail(int postId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodHackDetailPage(
          postId: postId,
          onChanged: () {
            if (mounted) unawaited(_loadPage(_requestedPage));
          },
        ),
      ),
    );
  }

  void _openReviewDetail(int reviewId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewDetailPage(reviewId: reviewId),
      ),
    );
  }

  Future<void> _openReviewForm() async {
    final reviewId = await Navigator.of(context).push(
      MaterialPageRoute<int>(builder: (_) => const ReviewFormPage()),
    );
    if (!mounted || reviewId == null) return;

    unawaited(_loadPage(_requestedPage));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ulasan berhasil diterbitkan.')),
    );
    _openReviewDetail(reviewId);
  }

  Future<void> _openFoodHackForm() async {
    final postId = await Navigator.of(context).push(
      MaterialPageRoute<int>(builder: (_) => const FoodHackFormPage()),
    );
    if (!mounted || postId == null) return;

    // Muat ulang halaman aktif tanpa mengubah pilihan filter atau posisi feed.
    unawaited(_loadPage(_requestedPage));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Food Hack berhasil diterbitkan.')),
    );
    _openFoodHackDetail(postId);
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isGuest = !request.loggedIn;
    final role = request.jsonData['role'];
    final isMerchant = !isGuest && role == 'merchant';
    final isCustomer = !isGuest && role == 'customer';
    final canCreateFoodHack = isCustomer || isMerchant;
    return Scaffold(
      backgroundColor: CommunityStyles.cream,
      appBar: buildCommunityAppBar(context),
      drawer: const AppDrawer(currentId: 'community'),
      bottomNavigationBar: canCreateFoodHack
          ? CommunityBottomAction(
              label: 'Tulis Food Hack',
              onPressed: _openFoodHackForm,
            )
          : null,
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: CommunityStyles.maxWidth),
            child: FutureBuilder<CommunityFeedPage>(
              future: _feed,
              builder: (context, snapshot) {
                final loading = _searchDebounce?.isActive == true ||
                    snapshot.connectionState == ConnectionState.waiting;
                final feed = loading ? null : snapshot.data;
                return RefreshIndicator(
                  color: CommunityStyles.ink,
                  onRefresh: () => loading
                      ? Future<void>.value()
                      : _loadPage(feed?.page ?? _requestedPage),
                  child: CustomScrollView(
                    controller: _scrollController,
                    // Gestur muat ulang tetap tersedia saat daftar kosong.
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          CommunityStyles.horizontalPadding,
                          16,
                          CommunityStyles.horizontalPadding,
                          24,
                        ),
                        sliver: SliverMainAxisGroup(
                          slivers: [
                            SliverToBoxAdapter(
                              child: _CommunityIntro(
                                isGuest: isGuest,
                                isMerchant: isMerchant,
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: CommunityFeedControls(
                                searchController: _searchController,
                                filters: _filters,
                                isGuest: isGuest,
                                onSearchChanged: _scheduleSearch,
                                onSearchSubmitted: (_) => _loadPage(1),
                                onFiltersChanged: (filters) =>
                                    _loadPage(1, filters: filters),
                              ),
                            ),
                            if (isCustomer &&
                                _filters.type != CommunityFeedType.foodHack)
                              SliverToBoxAdapter(
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: TextButton.icon(
                                    onPressed: _openReviewForm,
                                    icon: const Icon(Icons.star_border_rounded),
                                    label: const Text('Tulis Verified Review'),
                                  ),
                                ),
                              ),
                            if (feed != null && feed.posts.isNotEmpty)
                              ..._buildFeed(feed)
                            else
                              SliverToBoxAdapter(
                                child: _FeedStatus(
                                  child: loading
                                      ? const CircularProgressIndicator(
                                          color: CommunityStyles.ink,
                                          semanticsLabel: 'Memuat Community',
                                        )
                                      : feed != null
                                          ? Text(
                                              _emptyMessage,
                                              style: CommunityStyles.body,
                                              textAlign: TextAlign.center,
                                            )
                                          : Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Text(
                                                  'Feed Community gagal dimuat.',
                                                  style: CommunityStyles.body,
                                                  textAlign: TextAlign.center,
                                                ),
                                                TextButton(
                                                  onPressed: () =>
                                                      _loadPage(_requestedPage),
                                                  child:
                                                      const Text('Coba lagi'),
                                                ),
                                              ],
                                            ),
                                ),
                              ),
                            if (isGuest)
                              SliverToBoxAdapter(
                                child: ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    'Masuk untuk ikut berbagi',
                                    style: CommunityStyles.body.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right,
                                    size: 19,
                                    color: CommunityStyles.ink,
                                  ),
                                  onTap: () => AuthService.openLogin(context),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  String get _emptyMessage {
    if (_searchController.text.trim().isNotEmpty ||
        _filters.personalOnly ||
        _filters.rating != 0) {
      return 'Tidak ada postingan yang cocok.';
    }
    return switch (_filters.type) {
      CommunityFeedType.all => 'Belum ada postingan Community.',
      CommunityFeedType.foodHack => 'Belum ada Food Hack.',
      CommunityFeedType.review => 'Belum ada ulasan terverifikasi.',
    };
  }

  List<Widget> _buildFeed(CommunityFeedPage feed) {
    return [
      SliverList.builder(
        itemCount: feed.posts.length,
        itemBuilder: (context, index) {
          return switch (feed.posts[index]) {
            FoodHack post => CommunityPostCard.foodHack(
                post,
                onTap: () => _openFoodHackDetail(post.id),
              ),
            VerifiedReview post => CommunityPostCard.review(
                post,
                onTap: () => _openReviewDetail(post.id),
              ),
          };
        },
      ),
      if (feed.totalPages > 1)
        SliverToBoxAdapter(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              IconButton.outlined(
                tooltip: 'Halaman sebelumnya',
                onPressed: feed.page > 1
                    ? () => _loadPage(feed.page - 1, scrollToTop: true)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                'Halaman ${feed.page} dari ${feed.totalPages}',
                style: CommunityStyles.body,
              ),
              IconButton.outlined(
                tooltip: 'Halaman berikutnya',
                onPressed: feed.page < feed.totalPages
                    ? () => _loadPage(feed.page + 1, scrollToTop: true)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
    ];
  }
}

class _CommunityIntro extends StatelessWidget {
  const _CommunityIntro({required this.isGuest, required this.isMerchant});

  final bool isGuest;
  final bool isMerchant;

  @override
  Widget build(BuildContext context) {
    final (subtitle, bannerTitle, bannerBody) = switch ((isGuest, isMerchant)) {
      (true, _) => (
          'Tips hemat makanan dan kisah dari penyelamat surplus.',
          'Bagikan cara\nbaikmu.',
          'Baca Food Hack dan pengalaman pickup dari komunitas.',
        ),
      (_, true) => (
          'Ikuti diskusi dan tanggapi ulasan tokomu.',
          'Community LastBite',
          'Bagikan tips dari tokomu.',
        ),
      _ => (
          'Tips hemat makanan dan ulasan pickup.',
          'Bagikan cara\nbaikmu.',
          'Temukan ide dari penyelamat surplus lainnya.',
        ),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Community',
            style: CommunityStyles.heading.copyWith(fontSize: 36, height: 1.11),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            style: CommunityStyles.body.copyWith(color: CommunityStyles.muted),
          ),
          const SizedBox(height: 13),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CommunityStyles.ink,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bannerTitle,
                  style: CommunityStyles.heading.copyWith(
                    color: CommunityStyles.cream,
                    fontSize: 32,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  bannerBody,
                  style: CommunityStyles.body.copyWith(
                    color: CommunityStyles.cream,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedStatus extends StatelessWidget {
  const _FeedStatus({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: CommunityStyles.card,
      alignment: Alignment.center,
      child: child,
    );
  }
}
