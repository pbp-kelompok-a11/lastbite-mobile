import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../../../widgets/app_drawer.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_post_card.dart';
import '../widgets/community_styles.dart';

typedef _CommunityFeed = (List<FoodHack>, List<VerifiedReview>);

/// Menampilkan Food Hack dan ulasan terverifikasi pada halaman Community.
class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  late final CommunityApi _api;
  late Future<_CommunityFeed> _feed;

  @override
  void initState() {
    super.initState();
    _api = CommunityApi(context.read<CookieRequest>());
    // Simpan Future agar rebuild memakai hasil dari permintaan yang sama.
    _feed = _loadFeed();
  }

  Future<_CommunityFeed> _loadFeed() {
    // Kedua daftar independen, jadi permintaannya berjalan paralel.
    return (_api.fetchFoodHacks(), _api.fetchReviews()).wait;
  }

  /// Memulai permintaan baru dari gestur muat ulang atau tombol Coba lagi.
  Future<void> _refresh() async {
    final result = _loadFeed();
    setState(() {
      _feed = result;
    });
    try {
      await result;
    } catch (_) {
      // FutureBuilder menerima kegagalan dari Future yang sama. Selesaikan
      // callback ini agar indikator muat ulang bisa berhenti.
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isGuest = !request.loggedIn;
    final isMerchant =
        request.loggedIn && request.jsonData['role'] == 'merchant';
    return Scaffold(
      backgroundColor: CommunityStyles.cream,
      appBar: _buildAppBar(context),
      drawer: const AppDrawer(currentId: 'community'),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: CommunityStyles.maxWidth),
            child: FutureBuilder<_CommunityFeed>(
              future: _feed,
              builder: (context, snapshot) {
                final loading =
                    snapshot.connectionState == ConnectionState.waiting;
                final feed = snapshot.data;
                return RefreshIndicator(
                  color: CommunityStyles.ink,
                  onRefresh: () => loading ? Future<void>.value() : _refresh(),
                  child: CustomScrollView(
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
                            if (feed != null)
                              ..._buildFeed(feed)
                            else
                              SliverToBoxAdapter(
                                child: _FeedStatus(
                                  child: loading
                                      ? const CircularProgressIndicator(
                                          color: CommunityStyles.ink,
                                          semanticsLabel: 'Memuat Community',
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
                                              onPressed: _refresh,
                                              child: const Text('Coba lagi'),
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

  AppBar _buildAppBar(BuildContext context) {
    final canGoBack = Navigator.canPop(context);
    final buttonStyle = IconButton.styleFrom(
      backgroundColor: CommunityStyles.pill,
      foregroundColor: CommunityStyles.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    );
    return AppBar(
      backgroundColor: CommunityStyles.cream,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      centerTitle: true,
      titleSpacing: 0,
      title: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: CommunityStyles.maxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CommunityStyles.horizontalPadding,
          ),
          child: Row(
            children: [
              if (canGoBack) ...[
                IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back, size: 20),
                  style: buttonStyle,
                  onPressed: () => Navigator.maybePop(context),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  'Community',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CommunityStyles.body.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Menu akun dan modul',
                  icon: const Icon(Icons.person_outline, size: 21),
                  style: buttonStyle,
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFeed(_CommunityFeed feed) {
    final (foodHacks, reviews) = feed;
    return [
      SliverList.builder(
        itemCount: foodHacks.length,
        itemBuilder: (context, index) {
          return CommunityPostCard.foodHack(foodHacks[index]);
        },
      ),
      SliverList.builder(
        itemCount: reviews.length,
        itemBuilder: (context, index) {
          return CommunityPostCard.review(reviews[index]);
        },
      ),
      if (foodHacks.isEmpty || reviews.isEmpty)
        SliverToBoxAdapter(
          child: _FeedStatus(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (foodHacks.isEmpty)
                  const Text('Belum ada Food Hack.',
                      style: CommunityStyles.body),
                if (reviews.isEmpty)
                  const Text(
                    'Belum ada ulasan terverifikasi.',
                    style: CommunityStyles.body,
                  ),
              ],
            ),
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
