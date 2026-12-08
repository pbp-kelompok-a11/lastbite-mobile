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
import '../models/featured_bag.dart';
import '../services/home_api.dart';
import '../widgets/featured_bag_card.dart';
import '../widgets/home_hero.dart';

/// Peran pengguna yang menentukan isi Beranda.
enum _HomeRole { guest, customer, merchant }

/// Beranda LastBite sesuai Figma: berbeda untuk Guest, Customer, dan Merchant.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final HomeApi _api;

  /// Peran yang datanya sudah dimuat, supaya data dimuat ulang
  /// jika peran berubah (misalnya setelah login atau logout).
  _HomeRole? _loadedRole;
  Future<List<FeaturedBag>>? _bags;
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
    if (role == _HomeRole.merchant) {
      _summary = _api.fetchMerchantSummary()..ignore();
      _bags = null;
    } else {
      _bags = _api.fetchFeaturedBags()..ignore();
      _summary = null;
    }
    // ..ignore() menandai error sudah ditangani. Tanpa ini, jika bagian
    // paket belum terlihat di layar (FutureBuilder belum dibangun),
    // error dianggap tidak tertangani. FutureBuilder tetap menerima error-nya.
  }

  Future<void> _reload() async {
    final role = _loadedRole;
    if (role == null) return;
    final Future<Object?> pending;
    if (role == _HomeRole.merchant) {
      final summary = _api.fetchMerchantSummary();
      setState(() {
        _summary = summary;
      });
      pending = summary;
    } else {
      final bags = _api.fetchFeaturedBags();
      setState(() {
        _bags = bags;
      });
      pending = bags;
    }
    try {
      await pending;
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

  void _openAccount() {
    final request = context.read<CookieRequest>();
    if (request.loggedIn) {
      _scaffoldKey.currentState?.openDrawer();
    } else {
      AuthService.openLogin(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final role = _roleOf(request);
    _ensureLoaded(role);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: MerchantStyles.cream,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: MerchantStyles.cream,
        surfaceTintColor: Colors.transparent,
        titleSpacing: MerchantStyles.horizontalPadding,
        title: const _LastBiteLogo(),
        actions: [
          Padding(
            padding: const EdgeInsets.only(
              right: MerchantStyles.horizontalPadding - 4,
            ),
            child: IconButton(
              tooltip: request.loggedIn ? 'Akun' : 'Masuk',
              onPressed: _openAccount,
              style: IconButton.styleFrom(
                backgroundColor: MerchantStyles.pill,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.person_outline, color: MerchantStyles.ink),
            ),
          ),
        ],
      ),
      drawer: const AppDrawer(currentId: AppNavigator.homeId),
      bottomNavigationBar: const AppBottomNav(currentId: AppNavigator.homeId),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: MerchantStyles.maxWidth),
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
                children: switch (role) {
                  _HomeRole.guest => _guestContent(),
                  _HomeRole.customer =>
                    _customerContent(AuthService.username(request)),
                  _HomeRole.merchant =>
                    _merchantContent(AuthService.username(request)),
                },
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

  // ---------------- Customer ----------------

  List<Widget> _customerContent(String name) {
    return [
      HomeHero(
        title: '${homeGreeting(DateTime.now())},\n$name.',
        subtitle: 'Paket dari sekitar Depok siap kamu selamatkan hari ini.',
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          MerchantPill(
            label: 'Toko terdekat',
            selected: true,
            onTap: () => _openModule('merchant_store'),
          ),
          MerchantPill(label: 'Wishlist', onTap: _openWishlist),
        ],
      ),
      const SizedBox(height: 8),
      ..._featuredSection(),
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

  // ---------------- Merchant ----------------

  List<Widget> _merchantContent(String name) {
    return [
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
          return _MerchantDashboard(
            summary: summary,
            username: name,
            onOpenOrders: () => _openModule('order'),
            onOpenBags: () => _openModule('surprise_bag'),
            onOpenStore: _openManageStore,
            onOpenCommunity: () => _openModule('community'),
            onOpenAccount: _openAccount,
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

/// Isi Beranda Merchant: nama toko, status buka, dan pintasan pekerjaan.
class _MerchantDashboard extends StatelessWidget {
  const _MerchantDashboard({
    required this.summary,
    required this.username,
    required this.onOpenOrders,
    required this.onOpenBags,
    required this.onOpenStore,
    required this.onOpenCommunity,
    required this.onOpenAccount,
  });

  final MerchantHomeSummary summary;
  final String username;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenBags;
  final VoidCallback onOpenStore;
  final VoidCallback onOpenCommunity;
  final VoidCallback onOpenAccount;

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
        const SizedBox(height: 8),
        Text(
          store == null ? 'Halo, $username' : 'Kelola ${store.name}',
          style: MerchantStyles.heading.copyWith(fontSize: 34, height: 1.1),
        ),
        const SizedBox(height: 6),
        Text(
          store == null
              ? 'Buat profil toko supaya tokomu muncul di direktori.'
              : 'Pantau pesanan hari ini dan siapkan paket berikutnya.',
          style: MerchantStyles.body.copyWith(color: MerchantStyles.muted),
        ),
        const SizedBox(height: 14),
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
        MerchantActionTile(
          icon: Icons.storefront_outlined,
          title: 'Kelola toko',
          subtitle: 'Alamat, jam buka, dan foto',
          onTap: onOpenStore,
        ),
        MerchantActionTile(
          icon: Icons.forum_outlined,
          title: 'Community',
          subtitle: 'Baca Food Hack dan ulasan toko',
          onTap: onOpenCommunity,
        ),
        MerchantActionTile(
          icon: Icons.person_outline,
          title: 'Akun Merchant',
          subtitle: 'Pengaturan profil',
          onTap: onOpenAccount,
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: MerchantStyles.action,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.eco_outlined, size: 20, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text.rich(
            const TextSpan(
              children: [
                TextSpan(text: 'Last'),
                TextSpan(
                  text: 'Bite',
                  style: TextStyle(color: MerchantStyles.action),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MerchantStyles.body.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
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