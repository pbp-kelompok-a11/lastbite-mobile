import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/services/auth_service.dart';
import '../../core/app_navigator.dart';
import '../../modules/merchant_store/screens/manage_store_page.dart';
import '../../modules/merchant_store/screens/wishlist_page.dart';
import '../../modules/merchant_store/services/merchant_store_api.dart';
import '../../modules/merchant_store/widgets/merchant_action_tile.dart';
import '../../modules/merchant_store/widgets/merchant_status.dart';
import '../../modules/merchant_store/widgets/merchant_styles.dart';
import '../../modules/merchant_store/widgets/store_card.dart';
import '../../modules/module_registry.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/app_header.dart';
import '../models/featured_bag.dart';
import '../services/home_api.dart';
import '../widgets/featured_bag_card.dart';
import '../widgets/home_hero.dart';

/// Peran pengguna yang menentukan isi Beranda.
enum _HomeRole { guest, customer, merchant }

/// Beranda LastBite dengan tata letak bersama untuk akun yang sudah masuk.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeApi _api;

  /// Peran yang datanya sudah dimuat, supaya data dimuat ulang
  /// jika peran berubah (misalnya setelah login atau logout).
  _HomeRole? _loadedRole;
  late Future<List<FeaturedBag>> _bags;
  Future<MerchantHomeSummary>? _summary;

  @override
  void initState() {
    super.initState();
    _api = HomeApi(context.read<CookieRequest>());
  }

  _HomeRole _roleOf(CookieRequest request) {
    if (!request.loggedIn) return _HomeRole.guest;
    return request.jsonData['role'] == 'merchant'
        ? _HomeRole.merchant
        : _HomeRole.customer;
  }

  /// Muat data sekali untuk setiap peran.
  void _ensureLoaded(_HomeRole role) {
    if (_loadedRole == role) return;
    _loadedRole = role;
    _loadData(role);
  }

  void _loadData(_HomeRole role) {
    // FutureBuilder menampilkan error walau bagian ini baru dibangun saat digulir.
    _bags = _api.fetchFeaturedBags()..ignore();
    _summary = role == _HomeRole.merchant
        ? (_api.fetchMerchantSummary()..ignore())
        : null;
  }

  Future<void> _reload() async {
    final role = _loadedRole;
    if (role == null) return;
    setState(() => _loadData(role));
    try {
      await Future.wait<Object?>([
        _bags,
        if (_summary case final summary?) summary,
      ]);
    } catch (_) {
      // Kegagalan ditampilkan oleh FutureBuilder dari Future yang sama.
    }
  }

  void _openModule(String id) {
    for (final module in appModules) {
      if (module.id == id) {
        AppNavigator.openModule(Navigator.of(context), module);
        return;
      }
    }
  }

  void _openWishlist() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WishlistPage()),
    );
  }

  Future<void> _openManageStore() async {
    await AppNavigator.openPage(
      Navigator.of(context),
      id: AppBottomNav.manageStoreId,
      builder: (_) => const ManageStorePage(),
    );
    // Data toko bisa berubah di halaman Kelola toko.
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final role = _roleOf(request);
    _ensureLoaded(role);

    return Scaffold(
      backgroundColor: MerchantStyles.cream,
      appBar: const AppHeader(
        title: 'LastBite',
        leading: _LastBiteLogo(),
      ),
      drawer: const AppDrawer(currentId: AppNavigator.homeId),
      bottomNavigationBar: const AppBottomNav(currentId: AppNavigator.homeId),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: MerchantStyles.maxWidth),
            child: RefreshIndicator(
              color: MerchantStyles.ink,
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  MerchantStyles.horizontalPadding,
                  8,
                  MerchantStyles.horizontalPadding,
                  24,
                ),
                children: request.loggedIn
                    ? _signedInContent(
                        AuthService.displayName(request),
                        isMerchant: role == _HomeRole.merchant,
                      )
                    : _guestContent(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- Guest ----------------

  List<Widget> _guestContent() {
    return [
      const HomeHero(
        title: 'Good food deserves a second chance.',
        subtitle: 'Temukan makanan surplus dari toko di sekitarmu '
            'dan ambil langsung sebelum tutup.',
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => _openModule('surprise_bag'),
        style: FilledButton.styleFrom(
          backgroundColor: MerchantStyles.action,
          foregroundColor: MerchantStyles.cream,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Text('Jelajahi Surprise Bag'),
      ),
      const SizedBox(height: 4),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          'Cari toko terdekat',
          style: MerchantStyles.body.copyWith(
            color: MerchantStyles.action,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          size: 20,
          color: MerchantStyles.ink,
        ),
        onTap: () => _openModule('merchant_store'),
      ),
      ..._featuredSection(),
    ];
  }

  List<Widget> _signedInContent(String name, {required bool isMerchant}) {
    return [
      HomeHero(
        title: '${homeGreeting(DateTime.now())},\n$name.',
        subtitle: isMerchant
            ? 'Pantau tokomu dan siapkan paket surplus hari ini.'
            : 'Paket dari sekitar Depok siap kamu selamatkan hari ini.',
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (!isMerchant)
            MerchantPill(
              label: 'Jelajahi paket',
              selected: true,
              onTap: () => _openModule('surprise_bag'),
            ),
          MerchantPill(
            label: 'Toko terdekat',
            onTap: () => _openModule('merchant_store'),
          ),
          if (isMerchant)
            MerchantPill(
                label: 'Kelola toko', selected: true, onTap: _openManageStore)
          else
            MerchantPill(label: 'Wishlist', onTap: _openWishlist),
        ],
      ),
      const SizedBox(height: 8),
      ..._featuredSection(),
      if (isMerchant) ..._merchantSection(),
    ];
  }

  /// Judul "Paket pilihan hari ini" dan kartu paket dengan stok terbanyak.
  List<Widget> _featuredSection() {
    return [
      const SizedBox(height: 8),
      Text(
        'Paket pilihan hari ini',
        style: MerchantStyles.heading.copyWith(fontSize: 26),
      ),
      const SizedBox(height: 12),
      FutureBuilder<List<FeaturedBag>>(
        future: _bags,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const MerchantStatusBox.loading(label: 'Memuat paket');
          }
          final bags = snapshot.data;
          if (bags == null) {
            return MerchantStatusBox.message(
              _errorMessage(
                snapshot.error,
                'Paket pilihan belum bisa dimuat. Periksa koneksi lalu coba lagi.',
              ),
              onRetry: _reload,
            );
          }
          if (bags.isEmpty) {
            return const MerchantStatusBox.message(
              'Belum ada paket yang tersedia hari ini.',
            );
          }
          return Column(
            children: [
              for (final bag in bags)
                FeaturedBagCard(
                  bag: bag,
                  onTap: () => _openModule('surprise_bag'),
                ),
            ],
          );
        },
      ),
    ];
  }

  List<Widget> _merchantSection() {
    return [
      const SizedBox(height: 16),
      Text(
        'Ringkasan toko',
        style: MerchantStyles.heading.copyWith(fontSize: 26),
      ),
      const SizedBox(height: 12),
      FutureBuilder<MerchantHomeSummary>(
        future: _summary,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const MerchantStatusBox.loading(label: 'Memuat tokomu');
          }
          final summary = snapshot.data;
          if (summary == null) {
            return MerchantStatusBox.message(
              _errorMessage(
                snapshot.error,
                'Data tokomu belum bisa dimuat. Periksa koneksi lalu coba lagi.',
              ),
              onRetry: _reload,
            );
          }
          return _MerchantSummary(
            summary: summary,
            onOpenOrders: () => _openModule('order'),
            onOpenBags: () => _openModule('surprise_bag'),
            onOpenStore: _openManageStore,
          );
        },
      ),
    ];
  }

  String _errorMessage(Object? error, String fallback) {
    if (error is HomeApiException) return error.message;
    if (error is MerchantStoreApiException) return error.message;
    return fallback;
  }
}

/// Ringkasan operasional yang tampil setelah paket pilihan.
class _MerchantSummary extends StatelessWidget {
  const _MerchantSummary({
    required this.summary,
    required this.onOpenOrders,
    required this.onOpenBags,
    required this.onOpenStore,
  });

  final MerchantHomeSummary summary;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenBags;
  final VoidCallback onOpenStore;

  @override
  Widget build(BuildContext context) {
    final store = summary.store;
    final pending = summary.pendingOrders;
    final ordersSubtitle = pending == null
        ? 'Lihat reservasi yang masuk'
        : pending == 0
            ? 'Belum ada reservasi baru'
            : '$pending reservasi menunggu persiapan';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: MerchantStyles.pill,
          borderRadius: MerchantStyles.cardRadius,
          child: InkWell(
            onTap: onOpenStore,
            borderRadius: MerchantStyles.cardRadius,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store == null
                        ? 'Belum ada profil toko'
                        : storeHoursLine(store),
                    style: MerchantStyles.body.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    store == null
                        ? 'Ketuk untuk membuat profil toko'
                        : '${store.name} · ${shortAddress(store.address)}',
                    style: MerchantStyles.body.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        MerchantActionTile(
          icon: Icons.receipt_long_outlined,
          title: 'Pesanan masuk',
          subtitle: ordersSubtitle,
          onTap: onOpenOrders,
        ),
        MerchantActionTile(
          icon: Icons.shopping_bag_outlined,
          title: 'My Bags',
          subtitle: store == null
              ? 'Kelola paket Surprise Bag'
              : '${store.bagCount} paket aktif',
          onTap: onOpenBags,
        ),
      ],
    );
  }
}

/// Logo "LastBite" di kiri atas Beranda.
class _LastBiteLogo extends StatelessWidget {
  const _LastBiteLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: MerchantStyles.action,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.eco_outlined, size: 20, color: Colors.white),
    );
  }
}

/// Sapaan sesuai jam: pagi, siang, sore, atau malam.
String homeGreeting(DateTime now) {
  final hour = now.hour;
  if (hour >= 4 && hour < 11) return 'Selamat pagi';
  if (hour >= 11 && hour < 15) return 'Selamat siang';
  if (hour >= 15 && hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}

/// "Jl. Margonda Raya No. 18, Beji, Depok, Jawa Barat" -> "Beji, Depok".
/// Jika alamat pendek, kembalikan apa adanya.
String shortAddress(String address) {
  final parts = address
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length < 3) return address;
  return '${parts[1]}, ${parts[2]}';
}
