import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../models/merchant_store.dart';
import '../services/merchant_store_api.dart';
import '../widgets/bag_card.dart';
import '../widgets/merchant_status.dart';
import '../widgets/merchant_styles.dart';
import '../widgets/rating_stars.dart';
import '../widgets/store_photo.dart';
import 'wishlist_page.dart';

/// Detail toko: foto, alamat, jam buka, kontak, dan Surprise Bag tersedia.
/// Customer bisa menyimpan toko ke Wishlist dan memberi rating 1-5.
class StoreDetailPage extends StatefulWidget {
  const StoreDetailPage({super.key, required this.storeId, this.location});

  final int storeId;

  /// Lokasi pencarian dari direktori, dipakai untuk menghitung jarak.
  final SearchLocation? location;

  @override
  State<StoreDetailPage> createState() => _StoreDetailPageState();
}

class _StoreDetailPageState extends State<StoreDetailPage> {
  late final MerchantStoreApi _api;
  late Future<MerchantStore> _store;

  /// Status wishlist terbaru setelah tombol Simpan ditekan.
  /// null berarti mengikuti data dari server.
  bool? _wishlisted;
  bool _savingWishlist = false;

  /// Rating terbaru setelah customer mengetuk bintang.
  /// null berarti mengikuti data dari server.
  StoreRatingResult? _ratingResult;
  bool _savingRating = false;

  @override
  void initState() {
    super.initState();
    _api = MerchantStoreApi(context.read<CookieRequest>());
    _store = _fetch();
  }

  Future<MerchantStore> _fetch() {
    return _api.fetchStoreDetail(widget.storeId, location: widget.location);
  }

  Future<void> _reload() async {
    final result = _fetch();
    setState(() {
      _store = result;
      _wishlisted = null;
      _ratingResult = null;
    });
    try {
      await result;
    } catch (_) {
      // Kegagalan ditampilkan oleh FutureBuilder dari Future yang sama.
    }
  }

  Future<void> _toggleWishlist(MerchantStore store) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _savingWishlist = true;
    });
    String message;
    try {
      final result = await _api.toggleWishlist(store.id);
      if (!mounted) return;
      setState(() {
        _wishlisted = result.wishlisted;
      });
      message = result.message;
    } catch (error) {
      message = error is MerchantStoreApiException
          ? error.message
          : 'Wishlist gagal diperbarui. Coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _savingWishlist = false;
    });
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _rate(MerchantStore store, int value) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _savingRating = true;
    });
    String message;
    try {
      final result = await _api.rateStore(store.id, value);
      if (!mounted) return;
      setState(() {
        _ratingResult = result;
      });
      message = result.message;
    } catch (error) {
      message = error is MerchantStoreApiException
          ? error.message
          : 'Rating gagal disimpan. Coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _savingRating = false;
    });
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openWishlist() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WishlistPage(
          location: widget.location ?? SearchLocation.kampusUi,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    return Scaffold(
      backgroundColor: MerchantStyles.cream,
      appBar: const AppHeader(title: 'Merchant Store'),
      drawer: const AppDrawer(currentId: 'merchant_store'),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: MerchantStyles.maxWidth),
            child: FutureBuilder<MerchantStore>(
              future: _store,
              builder: (context, snapshot) {
                final store = snapshot.data;
                final loading =
                    snapshot.connectionState == ConnectionState.waiting;
                return RefreshIndicator(
                  color: MerchantStyles.ink,
                  onRefresh: _reload,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      MerchantStyles.horizontalPadding,
                      16,
                      MerchantStyles.horizontalPadding,
                      24,
                    ),
                    children: loading
                        ? const [MerchantStatusBox.loading()]
                        : store == null
                            ? [
                                MerchantStatusBox.message(
                                  _errorMessage(snapshot.error),
                                  onRetry: _reload,
                                ),
                              ]
                            : _buildDetail(store, isGuest: !request.loggedIn),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  String _errorMessage(Object? error) {
    if (error is MerchantStoreApiException) return error.message;
    return 'Detail toko gagal dimuat. Periksa koneksi lalu coba lagi.';
  }

  List<Widget> _buildDetail(MerchantStore fetched, {required bool isGuest}) {
    // Pakai rating terbaru jika customer baru saja memberi rating.
    final ratingResult = _ratingResult;
    final store = ratingResult == null
        ? fetched
        : fetched.copyWith(
            rating: ratingResult.rating,
            ratingCount: ratingResult.ratingCount,
            userRating: ratingResult.userRating,
          );
    final distance = store.distanceKm;
    final hoursRange = '${MerchantFormat.time(store.openingTime)}'
        '–${MerchantFormat.time(store.closingTime)}';
    final contact = [
      if (store.phone.isNotEmpty) store.phone,
      if (store.businessEmail.isNotEmpty) store.businessEmail,
    ].join(' · ');
    final rating = store.rating;
    final wishlisted = _wishlisted ?? store.wishlisted;
    // Sesuai frame "Detail toko · Tersimpan" di Figma.
    final justSaved = _wishlisted == true;
    final subtitle =
        justSaved ? 'Toko ditambahkan ke Wishlist.' : store.description;

    return [
      Text(
        store.name,
        style: MerchantStyles.heading.copyWith(fontSize: 34, height: 1.1),
      ),
      if (subtitle.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: MerchantStyles.body.copyWith(color: MerchantStyles.muted),
        ),
      ],
      const SizedBox(height: 14),
      StorePhoto(
        url: store.photoUrl,
        width: double.infinity,
        height: 190,
        radius: 17,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (store.canWishlist)
            MerchantPill(
              label: wishlisted ? 'Tersimpan' : 'Simpan',
              icon: wishlisted ? Icons.favorite : Icons.favorite_border,
              onTap: _savingWishlist ? null : () => _toggleWishlist(store),
            )
          else if (isGuest)
            MerchantPill(
              label: 'Simpan',
              icon: Icons.favorite_border,
              onTap: () => AuthService.openLogin(context),
            ),
          MerchantPill(
            label: store.isOpen ? 'Buka sekarang' : 'Sedang tutup',
            icon: Icons.schedule,
          ),
          MerchantPill(
            label: rating == null
                ? 'Belum ada rating'
                : '${MerchantFormat.rating(rating)}★ · ${store.ratingCount} rating',
            icon: Icons.star_outline,
          ),
        ],
      ),
      const SizedBox(height: 12),
      _InfoTile(
        icon: Icons.location_on_outlined,
        title: 'Alamat',
        subtitle: distance == null
            ? store.address
            : '${store.address}\n${MerchantFormat.distance(distance)} dari lokasi pencarian',
      ),
      if (store.canWishlist)
        _InfoTile(
          icon: Icons.favorite_border,
          title: 'Buka Wishlist',
          subtitle: 'Lihat semua toko yang disimpan',
          onTap: _openWishlist,
        ),
      _InfoTile(
        icon: Icons.schedule,
        title: '${store.isOpen ? 'Buka' : 'Tutup'} · $hoursRange',
        subtitle: 'Hari ini',
      ),
      _InfoTile(
        icon: Icons.storefront_outlined,
        title: 'Kontak toko',
        subtitle: contact.isEmpty ? '-' : contact,
      ),
      if (store.canRate)
        _RatingCard(
          userRating: store.userRating,
          onSelected: _savingRating ? null : (value) => _rate(store, value),
        )
      else if (isGuest)
        _InfoTile(
          icon: Icons.star_outline,
          title: 'Beri rating',
          subtitle: 'Masuk sebagai customer untuk memberi rating',
          onTap: () => AuthService.openLogin(context),
        ),
      const SizedBox(height: 8),
      Text(
        'Surprise Bag tersedia',
        style: MerchantStyles.heading.copyWith(fontSize: 24),
      ),
      const SizedBox(height: 10),
      if (store.bags.isEmpty)
        const MerchantStatusBox.message(
          'Belum ada paket yang tersedia di toko ini.',
        )
      else
        for (final bag in store.bags) BagCard(bag: bag),
    ];
  }
}

/// Kartu "Beri rating" untuk customer.
class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.userRating, required this.onSelected});

  /// 0 berarti customer belum memberi rating.
  final int userRating;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: MerchantStyles.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Beri rating',
            style: MerchantStyles.body.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            userRating == 0
                ? 'Ketuk bintang sesuai pengalamanmu di toko ini.'
                : 'Rating kamu: $userRating bintang. Ketuk bintang lain untuk mengubah.',
            style: MerchantStyles.body.copyWith(
              color: MerchantStyles.muted,
              fontSize: 12,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RatingStars(value: userRating, onSelected: onSelected),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// Jika diisi, kartu bisa diketuk dan menampilkan tanda panah.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: MerchantStyles.cardRadius,
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: MerchantStyles.card,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: MerchantStyles.pill,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 20, color: MerchantStyles.ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: MerchantStyles.body.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: MerchantStyles.body.copyWith(
                          color: MerchantStyles.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: MerchantStyles.ink,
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
