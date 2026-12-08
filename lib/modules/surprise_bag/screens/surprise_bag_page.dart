import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../../merchant_store/screens/merchant_store_page.dart';
import '../models/catalog_filters.dart';
import '../models/surprise_bag.dart';
import '../services/surprise_bag_api.dart';
import '../widgets/bag_catalog_card.dart';
import '../widgets/bag_status.dart';
import '../widgets/bag_styles.dart';
import '../widgets/catalog_filter_sheet.dart';

/// Halaman utama modul: katalog Surprise Bag dengan pencarian, filter,
/// urutan, paginasi, dan wishlist (khusus Customer).
class SurpriseBagPage extends StatefulWidget {
  const SurpriseBagPage({super.key});

  @override
  State<SurpriseBagPage> createState() => _SurpriseBagPageState();
}

class _SurpriseBagPageState extends State<SurpriseBagPage> {
  /// Opsi kategori jarang berubah, jadi disimpan selama aplikasi hidup
  /// (cache) agar tidak diminta ulang setiap halaman dibuka.
  static BagOptions? _cachedOptions;

  final _searchController = TextEditingController();
  late final SurpriseBagApi _api;
  Timer? _searchDebounce;

  BagOptions _options = _cachedOptions ?? BagOptions.fallback;
  CatalogFilters _filters = const CatalogFilters();

  final List<SurpriseBag> _bags = [];
  int _page = 1;
  int _totalPages = 1;
  int _count = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  /// Nomor permintaan terakhir. Respons lama (misalnya dari ketikan
  /// sebelumnya) diabaikan supaya hasil tidak tertukar.
  int _requestId = 0;

  /// Paket yang wishlist-nya sedang dikirim, mencegah ketukan ganda.
  final Set<String> _wishlistPending = {};

  @override
  void initState() {
    super.initState();
    _api = SurpriseBagApi(context.read<CookieRequest>());
    _loadOptions();
    _fetchFirstPage();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ---------------- Memuat data ----------------

  Future<void> _loadOptions() async {
    if (_cachedOptions != null) return;
    try {
      final options = await _api.fetchOptions();
      _cachedOptions = options;
      if (mounted) setState(() => _options = options);
    } catch (_) {
      // Tetap memakai BagOptions.fallback; katalog masih bisa dipakai.
    }
  }

  /// Muat ulang dari halaman 1 (filter berubah, tarik untuk refresh).
  Future<void> _reload() async {
    _searchDebounce?.cancel();
    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetchFirstPage();
  }

  Future<void> _fetchFirstPage() async {
    final requestId = ++_requestId;
    try {
      final result = await _api.fetchCatalog(filters: _filters);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _bags
          ..clear()
          ..addAll(result.results);
        _page = result.page;
        _totalPages = result.totalPages;
        _count = result.count;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = _messageOf(
          error,
          'Katalog gagal dimuat. Periksa koneksi lalu coba lagi.',
        );
      });
    }
  }

  /// "Halaman berikutnya": tambahkan halaman berikut di bawah daftar.
  Future<void> _loadMore() async {
    if (_loadingMore || _page >= _totalPages) return;
    final requestId = _requestId;
    setState(() => _loadingMore = true);
    try {
      final result =
          await _api.fetchCatalog(filters: _filters, page: _page + 1);
      if (!mounted || requestId != _requestId) return;
      final known = _bags.map((bag) => bag.id).toSet();
      setState(() {
        _bags.addAll(result.results.where((bag) => !known.contains(bag.id)));
        _page = result.page;
        _totalPages = result.totalPages;
        _count = result.count;
      });
    } catch (error) {
      if (mounted) {
        _showMessage(_messageOf(error, 'Halaman berikutnya gagal dimuat.'));
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _applyFilters(CatalogFilters filters) {
    _filters = filters;
    _reload();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    // Debounce: tunggu pengguna berhenti mengetik sebelum meminta ke server.
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (value.trim() == _filters.query.trim()) return;
      _applyFilters(_filters.copyWith(query: value));
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _applyFilters(_filters.copyWith(query: ''));
  }

  // ---------------- Aksi pengguna ----------------

  Future<void> _pickCategory() async {
    final value = await showBagChoiceSheet(
      context,
      title: 'Pilih kategori',
      choices: [
        const BagChoice(value: '', label: 'Semua kategori'),
        ..._options.categories,
      ],
      selected: _filters.category,
    );
    if (value != null && value != _filters.category) {
      _applyFilters(_filters.copyWith(category: value));
    }
  }

  Future<void> _pickSort() async {
    final value = await showBagChoiceSheet(
      context,
      title: 'Urutkan paket',
      choices: _sortChoices,
      selected: _filters.sort,
    );
    if (value != null && value != _filters.sort) {
      _applyFilters(_filters.copyWith(sort: value));
    }
  }

  Future<void> _openFilterSheet() async {
    final filters = await showCatalogFilterSheet(
      context,
      current: _filters,
      options: _options,
    );
    if (filters != null) _applyFilters(filters);
  }

  /// Chip "Semua": hapus kategori dan semua filter di sheet.
  void _clearAllFilters() {
    _applyFilters(
      _filters.copyWith(
        category: '',
        clearMinPrice: true,
        clearMaxPrice: true,
        includeSoldOut: false,
      ),
    );
  }

  /// Wishlist dengan optimistic UI: ikon hati langsung berubah, lalu
  /// dikembalikan seperti semula jika server menolak.
  Future<void> _toggleWishlist(SurpriseBag bag) async {
    if (!_wishlistPending.add(bag.id)) return;
    final wanted = !bag.isWishlisted;
    _replaceBag(bag.id, (current) => current.copyWith(isWishlisted: wanted));
    try {
      final result = await _api.toggleWishlist(bag.id);
      if (!mounted) return;
      _replaceBag(
        bag.id,
        (current) => current.copyWith(isWishlisted: result.wishlisted),
      );
      _showMessage(
        result.message.isNotEmpty
            ? result.message
            : result.wishlisted
                ? 'Disimpan ke wishlist.'
                : 'Dihapus dari wishlist.',
      );
    } catch (error) {
      if (!mounted) return;
      _replaceBag(bag.id, (current) => current.copyWith(isWishlisted: !wanted));
      _showMessage(_messageOf(error, 'Wishlist gagal diperbarui.'));
    } finally {
      _wishlistPending.remove(bag.id);
    }
  }

  void _replaceBag(String id, SurpriseBag Function(SurpriseBag) update) {
    final index = _bags.indexWhere((bag) => bag.id == id);
    if (index == -1) return;
    setState(() => _bags[index] = update(_bags[index]));
  }

  void _openStoreDirectory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MerchantStorePage()),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _messageOf(Object error, String fallback) =>
      error is SurpriseBagApiException ? error.message : fallback;

  /// Urutan "Terdekat" butuh lokasi pengguna, jadi tidak ditampilkan di sini.
  List<BagChoice> get _sortChoices => _options.sortOptions
      .where((choice) => choice.value != 'nearest')
      .toList();

  // ---------------- Tampilan ----------------

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final isGuest = !request.loggedIn;
    final isCustomer = !isGuest && request.jsonData['role'] == 'customer';

    return Scaffold(
      backgroundColor: BagStyles.cream,
      appBar: _buildAppBar(context),
      drawer: const AppDrawer(currentId: 'surprise_bag'),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: BagStyles.maxWidth),
            child: RefreshIndicator(
              color: BagStyles.green,
              onRefresh: _reload,
              child: CustomScrollView(
                // Tarik-untuk-refresh tetap bisa walau daftar kosong.
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      BagStyles.horizontalPadding,
                      16,
                      BagStyles.horizontalPadding,
                      24,
                    ),
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        SliverToBoxAdapter(child: _buildHeader(isGuest)),
                        SliverToBoxAdapter(child: _buildControls()),
                        ..._buildResults(isCustomer),
                        SliverToBoxAdapter(
                          child: _ExploreStoresTile(
                            isGuest: isGuest,
                            onTap: _openStoreDirectory,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    final buttonStyle = IconButton.styleFrom(
      backgroundColor: BagStyles.pill,
      foregroundColor: BagStyles.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    );
    return AppBar(
      backgroundColor: BagStyles.cream,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: BagStyles.horizontalPadding,
      title: Row(
        children: [
          if (Navigator.canPop(context)) ...[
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
              'LastBite',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BagStyles.body.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actions: [
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Menu akun dan modul',
            icon: const Icon(Icons.person_outline, size: 21),
            style: buttonStyle,
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        const SizedBox(width: BagStyles.horizontalPadding - 8),
      ],
    );
  }

  Widget _buildHeader(bool isGuest) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Surprise Bag',
            style: BagStyles.heading.copyWith(fontSize: 34, height: 1.1),
          ),
          const SizedBox(height: 4),
          Text(
            isGuest
                ? 'Cari paket surplus dan jadwal pickup.'
                : 'Paket surplus dari toko di sekitarmu.',
            style: BagStyles.body.copyWith(color: BagStyles.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    final filterCount = _filters.activeSheetFilters;
    final category = _filters.category;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) => TextField(
              key: const Key('catalog-search'),
              controller: _searchController,
              onChanged: _onSearchChanged,
              onSubmitted: (value) =>
                  _applyFilters(_filters.copyWith(query: value)),
              textInputAction: TextInputAction.search,
              style: BagStyles.body,
              decoration: BagStyles.input(
                hint: 'Cari nama paket atau makanan',
                prefixIcon: const Icon(Icons.search, color: BagStyles.ink),
              ).copyWith(
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Bisa digeser ke samping supaya chip tidak overflow di layar kecil.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                BagPill(
                  label: 'Semua',
                  selected: category.isEmpty && filterCount == 0,
                  onTap: _clearAllFilters,
                ),
                const SizedBox(width: 8),
                BagPill(
                  label: category.isEmpty
                      ? 'Kategori'
                      : _options.categoryLabel(category),
                  selected: category.isNotEmpty,
                  trailingIcon: Icons.expand_more,
                  onTap: _pickCategory,
                ),
                const SizedBox(width: 8),
                BagPill(
                  label: filterCount == 0 ? 'Filter' : 'Filter ($filterCount)',
                  icon: Icons.tune,
                  selected: filterCount > 0,
                  onTap: _openFilterSheet,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  _loading ? 'Memuat paket…' : '$_count paket',
                  style: BagStyles.body.copyWith(
                    color: BagStyles.muted,
                    fontSize: 12,
                  ),
                ),
              ),
              Flexible(
                flex: 2,
                child: TextButton.icon(
                  onPressed: _pickSort,
                  style: TextButton.styleFrom(foregroundColor: BagStyles.ink),
                  icon: const Icon(Icons.swap_vert, size: 18),
                  label: Text(
                    'Urutkan · ${_options.sortLabel(_filters.sort)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BagStyles.body.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildResults(bool isCustomer) {
    if (_loading) {
      return const [SliverToBoxAdapter(child: BagStatusBox.loading())];
    }
    final error = _error;
    if (error != null) {
      return [
        SliverToBoxAdapter(
          child: BagStatusBox.message(
            error,
            icon: Icons.wifi_off_outlined,
            onRetry: _reload,
          ),
        ),
      ];
    }
    if (_bags.isEmpty) {
      return [
        SliverToBoxAdapter(child: BagStatusBox.message(_emptyMessage())),
      ];
    }

    return [
      SliverList.builder(
        itemCount: _bags.length,
        itemBuilder: (context, index) {
          final bag = _bags[index];
          return BagCatalogCard(
            key: ValueKey(bag.id),
            bag: bag,
            onToggleWishlist: isCustomer ? () => _toggleWishlist(bag) : null,
          );
        },
      ),
      if (_page < _totalPages)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _loadingMore
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(color: BagStyles.green),
                    ),
                  )
                : FilledButton(
                    style: BagStyles.secondaryButton,
                    onPressed: _loadMore,
                    child: const Text('Halaman berikutnya →'),
                  ),
          ),
        ),
    ];
  }

  String _emptyMessage() {
    final query = _filters.query.trim();
    if (query.isNotEmpty) {
      return 'Tidak ada paket yang cocok dengan "$query".';
    }
    if (_filters.category.isNotEmpty || _filters.activeSheetFilters > 0) {
      return 'Tidak ada paket untuk filter ini. Coba reset filter.';
    }
    return 'Belum ada Surprise Bag yang tersedia saat ini.';
  }
}

/// Tautan ke direktori toko (modul Merchant Store).
class _ExploreStoresTile extends StatelessWidget {
  const _ExploreStoresTile({required this.isGuest, required this.onTap});

  final bool isGuest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: BagStyles.pill,
        borderRadius: BagStyles.cardRadius,
        child: ListTile(
          shape: const RoundedRectangleBorder(
            borderRadius: BagStyles.cardRadius,
          ),
          leading: const Icon(Icons.storefront_outlined, color: BagStyles.ink),
          title: Text(
            isGuest ? 'Direktori toko' : 'Jelajahi toko',
            style: BagStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            isGuest
                ? 'Lihat toko di sekitarmu'
                : 'Lihat penawaran berdasarkan lokasi',
            style: BagStyles.body.copyWith(
              color: BagStyles.muted,
              fontSize: 12,
            ),
          ),
          trailing: const Icon(Icons.chevron_right, color: BagStyles.ink),
          onTap: onTap,
        ),
      ),
    );
  }
}