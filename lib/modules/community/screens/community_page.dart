import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../models/community_feed.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_bottom_action.dart';
import '../widgets/community_feed_controls.dart';
import '../widgets/community_post_card.dart';
import '../widgets/community_styles.dart';
import 'food_hack_detail_page.dart';
import 'food_hack_form_page.dart';
import 'review_detail_page.dart';
import 'review_form_page.dart';

/// Halaman utama Community buat membaca Food Hack dan ulasan.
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
  // Kunci tombol suka per ID.
  // Postingan lain masih bisa kita sukai sambil menunggu.
  final _pendingLikes = <int>{};
  // Kalau request gagal, tombol Coba lagi perlu tahu tadi kita minta halaman berapa.
  int _requestedPage = 1;

  @override
  void initState() {
    super.initState();
    _api = CommunityApi(context.read<CookieRequest>());
    // Simpan Future supaya rebuild nggak memicu request baru.
    _feed = _fetchPage(_filters, 1);
  }

  @override
  // Saat keluar dari halaman, hentikan timer pencarian dan lepas kedua controller.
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
    // Setiap kali kita mengetik, timer 300 ms dimulai ulang.
    // Jadi, kita nggak kirim request untuk setiap huruf.
    setState(() {
      _searchDebounce = Timer(
        const Duration(milliseconds: 300),
        () => _loadPage(1),
      );
    });
  }

  // Kalau pencarian atau filter berubah, mulai lagi dari halaman 1.
  // Kalau kita tekan tombol halaman, pakai nomor yang dituju.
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
      // FutureBuilder mengabaikan hasil lama kalau sudah ada pencarian baru.
      _feed = result;
    });
    if (scrollToTop && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    try {
      await result;
    } catch (_) {
      // FutureBuilder yang menampilkan error.
      // Selesaikan proses refresh supaya indikatornya berhenti berputar.
    }
  }

  void _openFoodHackDetail(int postId, {bool showComments = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodHackDetailPage(
          postId: postId,
          showCommentsOnOpen: showComments,
          // Kalau detail berubah, callback ini meminta feed memuat ulang data.
          onChanged: () {
            if (mounted) unawaited(_refreshCurrentPage());
          },
        ),
      ),
    );
  }

  void _changeFilters(CommunityFeedFilters filters) {
    // Django butuh akun kita untuk memfilter Milikku dan Disukai.
    if (filters.personalOnly && !context.read<CookieRequest>().loggedIn) {
      AuthService.openLogin(context);
    } else {
      unawaited(_loadPage(1, filters: filters));
    }
  }

  Future<void> _refreshCurrentPage() async {
    // Kalau timer pencarian masih jalan, biarkan timer yang memuat halaman 1.
    // Kalau kita refresh sekarang juga, request-nya jadi dua kali.
    if (_searchDebounce?.isActive != true) await _loadPage(_requestedPage);
  }

  Future<void> _toggleLike(int postId) async {
    if (!context.read<CookieRequest>().loggedIn) {
      AuthService.openLogin(context);
      return;
    }
    // Cegah dua ketukan cepat sebelum tombol sempat dinonaktifkan.
    if (_pendingLikes.contains(postId)) return;
    setState(() => _pendingLikes.add(postId));
    try {
      await _api.toggleFoodHackUpvote(postId);
      if (mounted) await _refreshCurrentPage();
    } on FoodHackNotFound {
      if (mounted) await _refreshCurrentPage();
    } catch (error) {
      if (mounted) {
        final message = error is FoodHackMutationFailure
            ? error.message ?? 'Suka gagal diperbarui.'
            : 'Suka belum bisa dikonfirmasi.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
        // Kalau koneksi putus, bisa saja suka sudah tersimpan.
        // Cek lagi lewat feed.
        if (error is! FoodHackMutationFailure) await _refreshCurrentPage();
      }
    } finally {
      if (mounted) setState(() => _pendingLikes.remove(postId));
    }
  }

  void _openReviewDetail(int reviewId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewDetailPage(reviewId: reviewId),
      ),
    );
  }

  Future<void> _openReviewForm() async {
    // Form mengembalikan ID lewat Navigator.pop.
    // Kalau batal, hasilnya null.
    final reviewId = await Navigator.of(context).push(
      MaterialPageRoute<int>(builder: (_) => const ReviewFormPage()),
    );
    if (!mounted || reviewId == null) return;

    unawaited(_refreshCurrentPage());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ulasan berhasil diterbitkan.')),
    );
    // Kita bisa langsung buka detail tanpa menunggu feed selesai dimuat ulang.
    _openReviewDetail(reviewId);
  }

  Future<void> _openFoodHackForm() async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      AuthService.openLogin(context);
      return;
    }
    if (!_showFoodHackActions(request)) return;
    final postId = await Navigator.of(context).push(
      MaterialPageRoute<int>(builder: (_) => const FoodHackFormPage()),
    );
    if (!mounted || postId == null) return;

    // Sesudah posting, refresh halaman yang tadi kita buka tanpa mengganti filter.
    unawaited(_refreshCurrentPage());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Food Hack berhasil diterbitkan.')),
    );
    _openFoodHackDetail(postId);
  }

  bool _showFoodHackActions(CookieRequest request) {
    // Guest tetap bisa menekan tombol ini, tapi arahnya ke login.
    final role = request.jsonData['role'];
    return !request.loggedIn || role == 'customer' || role == 'merchant';
  }

  @override
  Widget build(BuildContext context) {
    // Pakai watch supaya tombol di halaman ikut berubah saat sesi login berubah.
    final request = context.watch<CookieRequest>();
    return Scaffold(
      backgroundColor: CommunityStyles.cream,
      appBar: const AppHeader(title: 'Community'),
      drawer: const AppDrawer(currentId: 'community'),
      bottomNavigationBar: _showFoodHackActions(request)
          ? CommunityBottomAction(
              label:
                  !request.loggedIn ? 'Masuk untuk berbagi' : 'Tulis Food Hack',
              onPressed: _openFoodHackForm,
            )
          : null,
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: CommunityStyles.maxWidth),
            child: FutureBuilder<CommunityFeedPage>(
              future: _feed,
              builder: (context, snapshot) => _buildFeedView(snapshot, request),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedView(
    AsyncSnapshot<CommunityFeedPage> snapshot,
    CookieRequest request,
  ) {
    final isGuest = !request.loggedIn;
    final role = request.jsonData['role'];
    final isMerchant = !isGuest && role == 'merchant';
    final isCustomer = !isGuest && role == 'customer';
    // Selama kita masih mengetik, jangan tampilkan hasil dari kata kunci sebelumnya.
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
        // Daftar kosong pun tetap bisa ditarik ke bawah buat refresh.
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
                    child: _CommunityIntro(isMerchant: isMerchant)),
                SliverToBoxAdapter(
                  child: CommunityFeedControls(
                    searchController: _searchController,
                    filters: _filters,
                    isGuest: isGuest,
                    onSearchChanged: _scheduleSearch,
                    onSearchSubmitted: (_) => _loadPage(1),
                    onFiltersChanged: _changeFilters,
                  ),
                ),
                // Hanya customer yang bisa menulis ulasan.
                // Sembunyikan tombolnya di tab Food Hack.
                if (isCustomer && _filters.type != CommunityFeedType.foodHack)
                  SliverToBoxAdapter(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _openReviewForm,
                        icon: const Icon(Icons.star_border_rounded),
                        label: const Text('Tulis ulasan'),
                      ),
                    ),
                  ),
                if (feed != null && feed.posts.isNotEmpty)
                  ..._buildPosts(feed, canLike: _showFoodHackActions(request))
                else
                  SliverToBoxAdapter(
                    child: _FeedStatus(
                      child: _buildFeedStatus(
                          loading: loading, failed: snapshot.hasError),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Bedakan kondisi loading, hasil kosong, dan request gagal.
  // Kalau request gagal, tampilkan tombol Coba lagi.
  Widget _buildFeedStatus({required bool loading, required bool failed}) {
    if (loading) {
      return const CircularProgressIndicator(
        color: CommunityStyles.ink,
        semanticsLabel: 'Memuat Community',
      );
    }
    if (!failed) {
      return Text(
        _emptyMessage,
        style: CommunityStyles.body,
        textAlign: TextAlign.center,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Feed Community gagal dimuat.',
          style: CommunityStyles.body,
          textAlign: TextAlign.center,
        ),
        TextButton(
          onPressed: () => _loadPage(_requestedPage),
          child: const Text('Coba lagi'),
        ),
      ],
    );
  }

  // Kalau ada filter, hasil kosong bisa berarti belum ada yang cocok.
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

  List<Widget> _buildPosts(CommunityFeedPage feed, {required bool canLike}) {
    return [
      SliverList.builder(
        itemCount: feed.posts.length,
        itemBuilder: (context, index) {
          // Dari jenis postingan, kita tentukan kartu dan halaman detail yang dibuka.
          return switch (feed.posts[index]) {
            FoodHack post => CommunityPostCard.foodHack(
                post,
                onTap: () => _openFoodHackDetail(post.id),
                onLike: canLike && !_pendingLikes.contains(post.id)
                    ? () => _toggleLike(post.id)
                    : null,
                onComments: () =>
                    _openFoodHackDetail(post.id, showComments: true),
              ),
            VerifiedReview post => CommunityPostCard.review(
                post,
                onTap: () => _openReviewDetail(post.id),
              ),
          };
        },
      ),
      // Sembunyikan tombol pindah halaman kalau hasilnya cuma satu halaman.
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
  const _CommunityIntro({required this.isMerchant});

  final bool isMerchant;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: CommunityStyles.pill,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isMerchant ? 'Cerita dari tokomu' : 'Food Hack dan ulasan',
              style: CommunityStyles.heading.copyWith(
                color: CommunityStyles.ink,
                fontSize: 26,
                height: 1.08,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isMerchant
                  ? 'Bagikan Food Hack dan tanggapi ulasan tokomu.'
                  : 'Cari ide mengolah makanan dan baca pengalaman pembeli.',
              style: CommunityStyles.body.copyWith(
                color: CommunityStyles.muted,
              ),
            ),
          ],
        ),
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
