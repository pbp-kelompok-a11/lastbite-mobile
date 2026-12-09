import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../../merchant_store/screens/store_detail_page.dart';
import '../../order/models/order.dart';
import '../../order/screens/order_detail_page.dart';
import '../../order/screens/reservation_page.dart';
import '../../order/services/order_api.dart';
import '../models/surprise_bag.dart';
import '../services/surprise_bag_api.dart';
import '../widgets/bag_catalog_card.dart';
import '../widgets/bag_status.dart';
import '../widgets/bag_styles.dart';

/// Detail satu Surprise Bag: foto, harga, jadwal pickup, deskripsi,
/// wishlist (Customer), tautan ke toko, dan tombol Reservasi.
class BagDetailPage extends StatefulWidget {
  const BagDetailPage({
    super.key,
    required this.bagId,
    this.initial,
    this.onChanged,
  });

  final String bagId;

  /// Data dari kartu katalog, ditampilkan langsung sambil memuat detail.
  final SurpriseBag? initial;

  /// Dipanggil setiap data paket berubah (wishlist, stok) agar katalog
  /// di belakangnya ikut diperbarui.
  final ValueChanged<SurpriseBag>? onChanged;

  @override
  State<BagDetailPage> createState() => _BagDetailPageState();
}

class _BagDetailPageState extends State<BagDetailPage> {
  late final SurpriseBagApi _api;
  SurpriseBag? _bag;
  bool _loading = true;
  String? _error;
  bool _wishlistBusy = false;

  @override
  void initState() {
    super.initState();
    _api = SurpriseBagApi(context.read<CookieRequest>());
    _bag = widget.initial;
    _fetch();
  }

  // ---------------- Data ----------------

  Future<void> _fetch() async {
    try {
      final bag = await _api.fetchDetail(widget.bagId);
      if (!mounted) return;
      setState(() {
        _bag = bag;
        _loading = false;
        _error = null;
      });
      widget.onChanged?.call(bag);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _messageOf(error, 'Detail paket gagal dimuat.');
      });
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetch();
  }

  void _update(SurpriseBag bag) {
    setState(() => _bag = bag);
    widget.onChanged?.call(bag);
  }

  // ---------------- Aksi ----------------

  /// Optimistic UI: chip langsung berubah, dikembalikan jika server menolak.
  Future<void> _toggleWishlist() async {
    final bag = _bag;
    if (bag == null || _wishlistBusy) return;
    _wishlistBusy = true;
    final wanted = !bag.isWishlisted;
    _update(bag.copyWith(isWishlisted: wanted));
    try {
      final result = await _api.toggleWishlist(bag.id);
      if (!mounted) return;
      _update(_bag!.copyWith(isWishlisted: result.wishlisted));
      _showMessage(
        result.message.isNotEmpty
            ? result.message
            : result.wishlisted
                ? 'Disimpan ke wishlist.'
                : 'Dihapus dari wishlist.',
      );
    } catch (error) {
      if (!mounted) return;
      _update(_bag!.copyWith(isWishlisted: !wanted));
      _showMessage(_messageOf(error, 'Wishlist gagal diperbarui.'));
    } finally {
      _wishlistBusy = false;
    }
  }

  void _openStore(int storeId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoreDetailPage(storeId: storeId),
      ),
    );
  }

  /// Lanjut ke langkah konfirmasi milik modul Order.
  Future<void> _reserve() async {
    final bag = _bag;
    if (bag == null) return;
    final orderApi = OrderApi(context.read<CookieRequest>());
    final order = await Navigator.of(context).push<Order>(
      MaterialPageRoute(
        builder: (_) => ReservationConfirmationPage(
          api: orderApi,
          bag: ReservableBag(
            id: bag.id,
            name: bag.name,
            merchantName: bag.storeName,
            imageUrl: bag.imageUrl ?? '',
            stock: bag.stock,
            price: bag.discountedPrice,
            pickupStart: bag.pickupStart,
            pickupEnd: bag.pickupEnd,
          ),
        ),
      ),
    );
    if (order == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Reservasi berhasil dibuat.'),
          action: SnackBarAction(
            label: 'Lihat pesanan',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => OrderDetailPage(
                  order: order,
                  api: orderApi,
                  isMerchant: false,
                ),
              ),
            ),
          ),
        ),
      );
    // Stok berkurang setelah reservasi, jadi muat ulang dari server.
    await _refresh();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _messageOf(Object error, String fallback) =>
      error is SurpriseBagApiException ? error.message : fallback;

  // ---------------- Tampilan ----------------

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final role = request.loggedIn ? request.jsonData['role'] : null;
    final bag = _bag;

    return Scaffold(
      backgroundColor: BagStyles.cream,
      appBar: const AppHeader(title: 'Surprise Bag'),
      drawer: const AppDrawer(currentId: 'surprise_bag'),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: BagStyles.maxWidth),
            child: RefreshIndicator(
              color: BagStyles.green,
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  BagStyles.horizontalPadding,
                  12,
                  BagStyles.horizontalPadding,
                  24,
                ),
                children: [
                  if (bag != null)
                    ..._buildContent(bag, isCustomer: role == 'customer')
                  else if (_loading)
                    const BagStatusBox.loading(label: 'Memuat detail paket')
                  else
                    BagStatusBox.message(
                      _error ?? 'Detail paket gagal dimuat.',
                      icon: Icons.wifi_off_outlined,
                      onRetry: _refresh,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar:
          bag == null ? null : _buildActionBar(bag, role: role as String?),
    );
  }

  List<Widget> _buildContent(SurpriseBag bag, {required bool isCustomer}) {
    final muted = BagStyles.body.copyWith(color: BagStyles.muted);
    final hasDiscount =
        bag.discountPercent > 0 && bag.originalPrice > bag.discountedPrice;
    final storeId = bag.storeId;

    return [
      Text(
        bag.name,
        style: BagStyles.heading.copyWith(fontSize: 30, height: 1.15),
      ),
      const SizedBox(height: 4),
      Text(
        [
          if (bag.storeName.isNotEmpty) bag.storeName,
          if (bag.categoryLabel.isNotEmpty) bag.categoryLabel,
        ].join(' · '),
        style: muted,
      ),
      if (bag.imageUrl?.isNotEmpty == true) ...[
        const SizedBox(height: 14),
        BagPhoto(url: bag.imageUrl, height: 196, radius: 17),
      ],
      const SizedBox(height: 14),
      Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            formatRupiah(bag.discountedPrice),
            style: BagStyles.body.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (hasDiscount) ...[
            Text(
              formatRupiah(bag.originalPrice),
              style: muted.copyWith(decoration: TextDecoration.lineThrough),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: BagStyles.lime,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Text(
                  '−${bag.discountPercent}%',
                  style: BagStyles.body.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (isCustomer)
            BagPill(
              key: const Key('detail-wishlist'),
              label: bag.isWishlisted ? 'Hapus dari favorit' : 'Simpan',
              icon: bag.isWishlisted ? Icons.favorite : Icons.favorite_border,
              selected: bag.isWishlisted,
              onTap: _toggleWishlist,
            ),
          if (storeId != null)
            BagPill(
              label: 'Lihat toko',
              icon: Icons.storefront_outlined,
              onTap: () => _openStore(storeId),
            ),
        ],
      ),
      const SizedBox(height: 16),
      _PickupCard(bag: bag),
      const SizedBox(height: 20),
      Text(
        'Tentang paket',
        style: BagStyles.heading.copyWith(fontSize: 22),
      ),
      const SizedBox(height: 6),
      Text(
        bag.description.trim().isEmpty
            ? 'Isi paket berupa makanan surplus pilihan toko hari ini.'
            : bag.description,
        style: BagStyles.body.copyWith(fontSize: 14, height: 1.5),
      ),
      if (_loading) ...[
        const SizedBox(height: 16),
        const LinearProgressIndicator(color: BagStyles.green),
      ],
    ];
  }

  /// Tombol bawah. Customer: Reservasi. Guest: ajakan masuk.
  /// Merchant tidak bisa memesan, jadi tombol tidak ditampilkan.
  Widget? _buildActionBar(SurpriseBag bag, {required String? role}) {
    if (role == 'merchant') return null;

    final String label;
    final VoidCallback? onPressed;
    if (role == null) {
      label = 'Masuk untuk reservasi';
      onPressed = () => AuthService.openLogin(context);
    } else if (bag.isSoldOut) {
      label = 'Stok habis';
      onPressed = null;
    } else if (!bag.isActive || (!_loading && !bag.canOrder)) {
      label = 'Paket tidak tersedia';
      onPressed = null;
    } else {
      label = 'Reservasi · ${formatRupiah(bag.discountedPrice)}';
      // Tunggu detail terbaru (can_order) sebelum bisa memesan.
      onPressed = _loading ? null : _reserve;
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BagStyles.cream,
        border: Border(top: BorderSide(color: BagStyles.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            BagStyles.horizontalPadding,
            10,
            BagStyles.horizontalPadding,
            10,
          ),
          child: FilledButton(
            key: const Key('detail-action'),
            style: BagStyles.primaryButton,
            onPressed: onPressed,
            child: Text(label, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}

/// Kartu hijau muda berisi jadwal pickup dan sisa stok.
class _PickupCard extends StatelessWidget {
  const _PickupCard({required this.bag});

  final SurpriseBag bag;

  @override
  Widget build(BuildContext context) {
    final store = bag.storeName.isEmpty ? 'toko' : bag.storeName;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BagStyles.pill,
        borderRadius: BagStyles.cardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.schedule, color: BagStyles.ink, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pickup hari ini · ${bag.pickupLabel}',
                  style: BagStyles.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  bag.isSoldOut
                      ? 'Paket habis untuk hari ini'
                      : 'Sisa ${bag.stock} paket · Ambil langsung di $store',
                  style: BagStyles.body.copyWith(color: BagStyles.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
