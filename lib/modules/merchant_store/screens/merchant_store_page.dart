import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../models/merchant_store.dart';
import '../services/device_location.dart';
import '../services/merchant_store_api.dart';
import '../widgets/location_sheet.dart';
import '../widgets/merchant_status.dart';
import '../widgets/merchant_styles.dart';
import '../widgets/store_card.dart';
import '../widgets/store_map.dart';
import 'manage_store_page.dart';
import 'store_detail_page.dart';
import 'wishlist_page.dart';

/// Tampilan direktori: daftar kartu atau peta.
enum _DirectoryView { list, map }

/// Pilihan radius sama dengan website (RADIUS_CHOICES = [1, 3, 5]).
const _radiusChoices = [1, 3, 5];

/// Halaman utama modul: direktori toko (tab Daftar dan Peta).
class MerchantStorePage extends StatefulWidget {
  const MerchantStorePage({super.key, this.findLocation = findDeviceLocation});

  /// Pencari lokasi GPS. Test mengganti ini dengan lokasi palsu.
  final LocationFinder findLocation;

  @override
  State<MerchantStorePage> createState() => _MerchantStorePageState();
}

class _MerchantStorePageState extends State<MerchantStorePage> {
  final _searchController = TextEditingController();
  late final MerchantStoreApi _api;
  late Future<List<MerchantStore>> _stores;
  Timer? _searchDebounce;

  SearchLocation _location = SearchLocation.kampusUi;
  int? _radiusKm;
  bool _openOnly = false;
  _DirectoryView _view = _DirectoryView.list;
  int? _selectedStoreId;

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
      radiusKm: _radiusKm,
      openOnly: _openOnly,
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

  void _setRadius(int? radiusKm) {
    if (radiusKm == _radiusKm) return;
    _radiusKm = radiusKm;
    _reload();
  }

  void _toggleOpenOnly() {
    _openOnly = !_openOnly;
    _reload();
  }

  Future<void> _changeLocation() async {
    final location = await showLocationSheet(
      context,
      api: _api,
      current: _location,
      findLocation: widget.findLocation,
    );
    if (location == null || !mounted) return;
    _location = location;
    await _reload();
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

  Future<void> _openManageStore() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ManageStorePage()),
    );
    // Toko bisa berubah (diedit, dinonaktifkan, dihapus) di halaman itu.
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isGuest = !request.loggedIn;
    final role = request.loggedIn ? request.jsonData['role'] : null;
    final isCustomer = role == 'customer';
    final isMerchant = role == 'merchant';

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
                              child: _DirectoryIntro(
                                isGuest: isGuest,
                                view: _view,
                                onViewChanged: (view) => setState(() {
                                  _view = view;
                                }),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: _DirectoryControls(
                                searchController: _searchController,
                                location: _location,
                                radiusKm: _radiusKm,
                                openOnly: _openOnly,
                                onSearchChanged: _scheduleSearch,
                                onSearchSubmitted: (_) => _reload(),
                                onChangeLocation: _changeLocation,
                                onRadiusChanged: _setRadius,
                                onOpenOnlyToggled: _toggleOpenOnly,
                              ),
                            ),
                            ..._buildResults(snapshot, loading),
                            if (isCustomer)
                              SliverToBoxAdapter(
                                child: _PageLink(
                                  title: 'Buka Wishlist',
                                  icon: Icons.favorite_border,
                                  onTap: _openWishlist,
                                ),
                              ),
                            if (isMerchant)
                              SliverToBoxAdapter(
                                child: _PageLink(
                                  title: 'Kelola toko',
                                  icon: Icons.storefront_outlined,
                                  onTap: _openManageStore,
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
    if (_view == _DirectoryView.map) {
      return [SliverToBoxAdapter(child: _buildMap(stores))];
    }
    if (stores.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MerchantStatusBox.message(_emptyMessage()),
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

  String _emptyMessage() {
    if (_searchController.text.trim().isNotEmpty) {
      return 'Tidak ada toko yang cocok dengan pencarianmu.';
    }
    final radius = _radiusKm;
    if (radius != null) {
      return 'Tidak ada toko dalam radius $radius km. Coba perbesar radius.';
    }
    if (_openOnly) return 'Belum ada toko yang sedang buka.';
    return 'Belum ada toko yang terdaftar.';
  }

  /// Toko yang kartunya tampil di bawah peta. Bawaannya toko terdekat.
  MerchantStore? _selectedStore(List<MerchantStore> mapped) {
    for (final store in mapped) {
      if (store.id == _selectedStoreId) return store;
    }
    return mapped.isEmpty ? null : mapped.first;
  }

  Widget _buildMap(List<MerchantStore> stores) {
    final mapped = stores.where((store) => store.hasCoordinates).toList();
    final hidden = stores.length - mapped.length;
    final selected = _selectedStore(mapped);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: MerchantStyles.cardRadius,
          child: SizedBox(
            height: 340,
            child: StoreMap(
              // Kunci baru membuat peta kembali ke titik dan zoom awal
              // setiap kali lokasi atau radius berubah.
              key: ValueKey(
                '${_location.latitude},${_location.longitude},$_radiusKm',
              ),
              stores: mapped,
              center: _location,
              radiusKm: _radiusKm,
              selectedStoreId: selected?.id,
              onSelectStore: (store) => setState(() {
                _selectedStoreId = store.id;
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (selected == null)
          MerchantStatusBox.message(
            stores.isEmpty
                ? _emptyMessage()
                : 'Toko di hasil pencarian belum punya titik di peta.',
          )
        else ...[
          Text(
            'Ketuk penanda untuk melihat toko lain.',
            style: MerchantStyles.body.copyWith(
              color: MerchantStyles.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          StoreCard(
            store: selected,
            onTap: () => _openDetail(selected),
          ),
        ],
        if (hidden > 0 && selected != null)
          Text(
            '$hidden toko belum punya titik di peta. Lihat di tab Daftar.',
            style: MerchantStyles.body.copyWith(
              color: MerchantStyles.muted,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}

/// Tautan ke halaman lain: "Buka Wishlist" (customer)
/// atau "Kelola toko" (merchant).
class _PageLink extends StatelessWidget {
  const _PageLink(
      {required this.title, required this.icon, required this.onTap});

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: MerchantStyles.pill,
        borderRadius: MerchantStyles.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(icon, color: MerchantStyles.ink),
          title: Text(
            title,
            style: MerchantStyles.body.copyWith(fontWeight: FontWeight.w700),
          ),
          trailing: const Icon(Icons.chevron_right, color: MerchantStyles.ink),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _DirectoryIntro extends StatelessWidget {
  const _DirectoryIntro({
    required this.isGuest,
    required this.view,
    required this.onViewChanged,
  });

  final bool isGuest;
  final _DirectoryView view;
  final ValueChanged<_DirectoryView> onViewChanged;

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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MerchantPill(
                label: 'Daftar',
                icon: Icons.view_list_outlined,
                selected: view == _DirectoryView.list,
                onTap: () => onViewChanged(_DirectoryView.list),
              ),
              MerchantPill(
                label: 'Peta',
                icon: Icons.map_outlined,
                selected: view == _DirectoryView.map,
                onTap: () => onViewChanged(_DirectoryView.map),
              ),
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
    required this.radiusKm,
    required this.openOnly,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onChangeLocation,
    required this.onRadiusChanged,
    required this.onOpenOnlyToggled,
  });

  final TextEditingController searchController;
  final SearchLocation location;
  final int? radiusKm;
  final bool openOnly;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onChangeLocation;
  final ValueChanged<int?> onRadiusChanged;
  final VoidCallback onOpenOnlyToggled;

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
          Material(
            color: MerchantStyles.pill,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onChangeLocation,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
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
                    const SizedBox(width: 6),
                    Text(
                      'Ubah',
                      style: MerchantStyles.body.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MerchantPill(
                label: 'Semua jarak',
                selected: radiusKm == null,
                onTap: () => onRadiusChanged(null),
              ),
              for (final radius in _radiusChoices)
                MerchantPill(
                  label: '$radius km',
                  selected: radiusKm == radius,
                  onTap: () => onRadiusChanged(radius),
                ),
              MerchantPill(
                label: 'Buka sekarang',
                icon: Icons.schedule,
                selected: openOnly,
                onTap: onOpenOnlyToggled,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
