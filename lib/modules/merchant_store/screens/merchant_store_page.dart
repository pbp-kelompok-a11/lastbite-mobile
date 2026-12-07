import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../models/merchant_store.dart';
import '../services/merchant_store_api.dart';
import '../widgets/merchant_app_bar.dart';
import '../widgets/merchant_status.dart';
import '../widgets/merchant_styles.dart';
import '../widgets/store_card.dart';
import 'store_detail_page.dart';
import 'wishlist_page.dart';

/// Halaman utama modul: direktori toko (tab Daftar).
class MerchantStorePage extends StatefulWidget {
  const MerchantStorePage({super.key});

  @override
  State<MerchantStorePage> createState() => _MerchantStorePageState();
}

class _MerchantStorePageState extends State<MerchantStorePage> {
  final _searchController = TextEditingController();
  late final MerchantStoreApi _api;
  late Future<List<MerchantStore>> _stores;
  Timer? _searchDebounce;
  final SearchLocation _location = SearchLocation.kampusUi;

  @override
  void initState() {
    super.initState();
    _api = MerchantStoreApi(context.read<CookieRequest>());
    // Simpan Future agar rebuild memakai hasil dari permintaan yang sama.
    _stores = _fetchStores();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<List<MerchantStore>> _fetchStores() {
    return _api.fetchStores(
      query: _searchController.text,
      location: _location,
    );
  }

  void _scheduleSearch(String _) {
    _searchDebounce?.cancel();
    // Tunggu pengguna berhenti mengetik sebelum meminta data ke server.
    _searchDebounce = Timer(const Duration(milliseconds: 400), _reload);
  }

  Future<void> _reload() async {
    _searchDebounce?.cancel();
    final result = _fetchStores();
    setState(() {
      _stores = result;
    });
    try {
      await result;
    } catch (_) {
      // Kegagalan ditampilkan oleh FutureBuilder dari Future yang sama.
    }
  }

  void _openDetail(MerchantStore store) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoreDetailPage(storeId: store.id, location: _location),
      ),
    );
  }

  void _openWishlist() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WishlistPage(location: _location),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isGuest = !request.loggedIn;
    final isCustomer =
        request.loggedIn && request.jsonData['role'] == 'customer';

    return Scaffold(
      backgroundColor: MerchantStyles.cream,
      appBar: buildMerchantAppBar(context),
      drawer: const AppDrawer(currentId: 'merchant_store'),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: MerchantStyles.maxWidth),
            child: FutureBuilder<List<MerchantStore>>(
              future: _stores,
              builder: (context, snapshot) {
                final loading =
                    snapshot.connectionState == ConnectionState.waiting;
                return RefreshIndicator(
                  color: MerchantStyles.ink,
                  onRefresh: _reload,
                  child: CustomScrollView(
                    // Gestur muat ulang tetap tersedia saat daftar kosong.
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          MerchantStyles.horizontalPadding,
                          16,
                          MerchantStyles.horizontalPadding,
                          24,
                        ),
                        sliver: SliverMainAxisGroup(
                          slivers: [
                            SliverToBoxAdapter(
                              child: _DirectoryIntro(isGuest: isGuest),
                            ),
                            SliverToBoxAdapter(
                              child: _DirectoryControls(
                                searchController: _searchController,
                                location: _location,
                                onSearchChanged: _scheduleSearch,
                                onSearchSubmitted: (_) => _reload(),
                              ),
                            ),
                            ..._buildResults(snapshot, loading),
                            if (isCustomer)
                              SliverToBoxAdapter(
                                child: _WishlistLink(onTap: _openWishlist),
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

  List<Widget> _buildResults(
    AsyncSnapshot<List<MerchantStore>> snapshot,
    bool loading,
  ) {
    if (loading) {
      return const [
        SliverToBoxAdapter(child: MerchantStatusBox.loading()),
      ];
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      final message = error is MerchantStoreApiException
          ? error.message
          : 'Daftar toko gagal dimuat. Periksa koneksi lalu coba lagi.';
      return [
        SliverToBoxAdapter(
          child: MerchantStatusBox.message(message, onRetry: _reload),
        ),
      ];
    }

    final stores = snapshot.data ?? const <MerchantStore>[];
    if (stores.isEmpty) {
      final searching = _searchController.text.trim().isNotEmpty;
      return [
        SliverToBoxAdapter(
          child: MerchantStatusBox.message(
            searching
                ? 'Tidak ada toko yang cocok dengan pencarianmu.'
                : 'Belum ada toko yang terdaftar.',
          ),
        ),
      ];
    }

    return [
      SliverList.builder(
        itemCount: stores.length,
        itemBuilder: (context, index) {
          final store = stores[index];
          return StoreCard(store: store, onTap: () => _openDetail(store));
        },
      ),
    ];
  }
}

class _WishlistLink extends StatelessWidget {
  const _WishlistLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        'Buka Wishlist',
        style: MerchantStyles.body.copyWith(fontWeight: FontWeight.w700),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        size: 20,
        color: MerchantStyles.ink,
      ),
      onTap: onTap,
    );
  }
}

class _DirectoryIntro extends StatelessWidget {
  const _DirectoryIntro({required this.isGuest});

  final bool isGuest;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Toko terdekat',
            style: MerchantStyles.heading.copyWith(fontSize: 34, height: 1.1),
          ),
          const SizedBox(height: 6),
          Text(
            isGuest
                ? 'Temukan toko yang menawarkan makanan surplus.'
                : 'Temukan gerai penyelamat makanan di sekitarmu.',
            style: MerchantStyles.body.copyWith(color: MerchantStyles.muted),
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MerchantPill(label: 'Daftar', selected: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _DirectoryControls extends StatelessWidget {
  const _DirectoryControls({
    required this.searchController,
    required this.location,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
  });

  final TextEditingController searchController;
  final SearchLocation location;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            onSubmitted: onSearchSubmitted,
            textInputAction: TextInputAction.search,
            style: MerchantStyles.body,
            decoration: InputDecoration(
              hintText: 'Cari nama toko atau alamat',
              prefixIcon: const Icon(Icons.search, color: MerchantStyles.ink),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: MerchantStyles.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: MerchantStyles.line),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: MerchantStyles.pill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: MerchantStyles.ink,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Lokasi pencarian · ${location.label}',
                    style: MerchantStyles.body.copyWith(fontSize: 12),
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