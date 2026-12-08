import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../models/merchant_store.dart';
import '../models/store_wishlist.dart';
import '../services/merchant_store_api.dart';
import '../widgets/bag_card.dart';
import '../widgets/merchant_status.dart';
import '../widgets/merchant_styles.dart';
import '../widgets/store_card.dart';
import 'store_detail_page.dart';

enum _WishlistTab { stores, bags }

/// Wishlist customer: tab Toko dan tab Surprise Bag.
class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key, this.location = SearchLocation.kampusUi});

  /// Dipakai untuk menghitung jarak toko di Wishlist.
  final SearchLocation location;

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  late final MerchantStoreApi _api;
  late Future<StoreWishlist> _wishlist;
  _WishlistTab _tab = _WishlistTab.stores;

  @override
  void initState() {
    super.initState();
    _api = MerchantStoreApi(context.read<CookieRequest>());
    _wishlist = _fetch();
  }

  Future<StoreWishlist> _fetch() {
    return _api.fetchWishlist(location: widget.location);
  }

  Future<void> _reload() async {
    final result = _fetch();
    setState(() {
      _wishlist = result;
    });
    try {
      await result;
    } catch (_) {
      // Kegagalan ditampilkan oleh FutureBuilder dari Future yang sama.
    }
  }

  Future<void> _openStore(MerchantStore store) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoreDetailPage(
          storeId: store.id,
          location: widget.location,
        ),
      ),
    );
    // Toko bisa saja dihapus dari Wishlist di halaman detail.
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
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
            child: FutureBuilder<StoreWishlist>(
              future: _wishlist,
              builder: (context, snapshot) {
                final loading =
                    snapshot.connectionState == ConnectionState.waiting;
                final data = loading ? null : snapshot.data;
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
                    children: [
                      Text(
                        'Wishlist',
                        style: MerchantStyles.heading.copyWith(
                          fontSize: 34,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _tab == _WishlistTab.stores
                            ? 'Temukan lagi toko dan paket yang kamu simpan.'
                            : 'Paket dalam Wishlist bergantung pada stok.',
                        style: MerchantStyles.body.copyWith(
                          color: MerchantStyles.muted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          MerchantPill(
                            label: 'Toko · ${data?.stores.length ?? 0}',
                            selected: _tab == _WishlistTab.stores,
                            onTap: () => setState(() {
                              _tab = _WishlistTab.stores;
                            }),
                          ),
                          MerchantPill(
                            label: 'Surprise Bag · ${data?.bags.length ?? 0}',
                            selected: _tab == _WishlistTab.bags,
                            onTap: () => setState(() {
                              _tab = _WishlistTab.bags;
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ..._buildContent(snapshot, loading),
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

  List<Widget> _buildContent(
    AsyncSnapshot<StoreWishlist> snapshot,
    bool loading,
  ) {
    if (loading) {
      return const [MerchantStatusBox.loading(label: 'Memuat Wishlist')];
    }
    final data = snapshot.data;
    if (data == null) {
      final error = snapshot.error;
      return [
        MerchantStatusBox.message(
          error is MerchantStoreApiException
              ? error.message
              : 'Wishlist gagal dimuat. Periksa koneksi lalu coba lagi.',
          onRetry: _reload,
        ),
      ];
    }

    if (_tab == _WishlistTab.stores) {
      if (data.stores.isEmpty) {
        return const [
          MerchantStatusBox.message(
            'Belum ada toko yang kamu simpan. Tekan "Simpan" di halaman detail toko.',
          ),
        ];
      }
      return [
        for (final store in data.stores)
          StoreCard(
            store: store,
            footer: store.bagCount > 0
                ? '${store.bagCount} Surprise Bag tersedia'
                : 'Belum ada Surprise Bag',
            onTap: () => _openStore(store),
          ),
      ];
    }

    if (data.bags.isEmpty) {
      return const [
        MerchantStatusBox.message('Belum ada Surprise Bag yang kamu simpan.'),
      ];
    }
    return [for (final bag in data.bags) BagCard(bag: bag)];
  }
}
