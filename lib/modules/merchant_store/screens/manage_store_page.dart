import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/app_navigator.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../../module_registry.dart';
import '../models/merchant_store.dart';
import '../models/store_form_data.dart';
import '../services/merchant_store_api.dart';
import '../widgets/merchant_action_tile.dart';
import '../widgets/merchant_status.dart';
import '../widgets/merchant_styles.dart';
import '../widgets/store_card.dart';
import 'store_detail_page.dart';
import 'store_form_page.dart';

/// Kelola toko untuk merchant: buat, edit, aktif/nonaktif, hapus,
/// dan pintasan ke modul Surprise Bag untuk mengelola paket.
class ManageStorePage extends StatefulWidget {
  const ManageStorePage({super.key});

  @override
  State<ManageStorePage> createState() => _ManageStorePageState();
}

class _ManageStorePageState extends State<ManageStorePage> {
  late final MerchantStoreApi _api;
  late Future<MerchantStore?> _store;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _api = MerchantStoreApi(context.read<CookieRequest>());
    _store = _api.fetchMyStore();
  }

  Future<void> _reload() async {
    final result = _api.fetchMyStore();
    setState(() {
      _store = result;
    });
    try {
      await result;
    } catch (_) {
      // Kegagalan ditampilkan oleh FutureBuilder dari Future yang sama.
    }
  }

  void _showMessage(String message) {
    if (message.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Buka form Buat/Edit. Setelah tersimpan, tampilkan pesan dan muat ulang.
  Future<void> _openForm([MerchantStore? store]) async {
    final result = await Navigator.of(context).push<StoreSaveResult>(
      MaterialPageRoute(builder: (_) => StoreFormPage(store: store)),
    );
    if (result == null || !mounted) return;
    final warning = result.warning;
    _showMessage(
        warning == null ? result.message : '${result.message} $warning');
    await _reload();
  }

  Future<void> _toggleActive() async {
    setState(() {
      _busy = true;
    });
    String message;
    try {
      final result = await _api.toggleStoreActive();
      message = result.message;
    } catch (error) {
      message = error is MerchantStoreApiException
          ? error.message
          : 'Status toko gagal diubah. Coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
    });
    _showMessage(message);
    await _reload();
  }

  Future<void> _confirmDelete(MerchantStore store) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus toko?'),
        content: Text(
          '"${store.name}" akan dihapus dari direktori beserta data '
          'wishlist dan ratingnya. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: MerchantStyles.closed,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
    });
    String message;
    try {
      message = await _api.deleteStore();
    } catch (error) {
      message = error is MerchantStoreApiException
          ? error.message
          : 'Toko gagal dihapus. Coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
    });
    _showMessage(message);
    await _reload();
  }

  void _openPublicPage(MerchantStore store) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoreDetailPage(storeId: store.id),
      ),
    );
  }

  /// Paket dikelola di modul Surprise Bag (milik anggota lain).
  void _openSurpriseBag() {
    for (final module in appModules) {
      if (module.id == 'surprise_bag') {
        AppNavigator.openModule(Navigator.of(context), module);
        return;
      }
    }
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
            child: FutureBuilder<MerchantStore?>(
              future: _store,
              builder: (context, snapshot) {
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
                    children: [
                      Text(
                        'Kelola toko',
                        style: MerchantStyles.heading.copyWith(
                          fontSize: 34,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Atur profil toko yang tampil di direktori dan peta.',
                        style: MerchantStyles.body.copyWith(
                          color: MerchantStyles.muted,
                        ),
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
    AsyncSnapshot<MerchantStore?> snapshot,
    bool loading,
  ) {
    if (loading) return const [MerchantStatusBox.loading()];
    if (snapshot.hasError) {
      final error = snapshot.error;
      return [
        MerchantStatusBox.message(
          error is MerchantStoreApiException
              ? error.message
              : 'Data tokomu gagal dimuat. Periksa koneksi lalu coba lagi.',
          onRetry: _reload,
        ),
      ];
    }

    final store = snapshot.data;
    if (store == null) {
      return [
        const MerchantStatusBox.message(
          'Kamu belum punya profil toko. Buat sekarang supaya tokomu '
          'muncul di direktori dan peta.',
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _openForm(),
          style: FilledButton.styleFrom(
            backgroundColor: MerchantStyles.ink,
            foregroundColor: MerchantStyles.cream,
            minimumSize: const Size.fromHeight(48),
          ),
          icon: const Icon(Icons.add_business_outlined),
          label: const Text('Buat profil toko'),
        ),
      ];
    }

    return [
      StoreCard(
        store: store,
        footer: store.isActive
            ? 'Aktif · tampil di direktori'
            : 'Nonaktif · disembunyikan dari direktori',
        onTap: () => _openPublicPage(store),
      ),
      if (!store.hasCoordinates)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Alamat tokomu belum ditemukan di peta, jadi toko belum muncul '
            'di tab Peta dan filter jarak. Perbarui alamat dengan nama jalan, '
            'kelurahan, dan kota yang lebih jelas.',
            style: MerchantStyles.body.copyWith(
              color: MerchantStyles.closed,
              fontSize: 12,
            ),
          ),
        ),
      MerchantActionTile(
        icon: Icons.edit_outlined,
        title: 'Edit profil toko',
        subtitle: 'Nama, alamat, jam buka, kontak, dan foto',
        onTap: _busy ? null : () => _openForm(store),
      ),
      MerchantActionTile(
        icon: Icons.shopping_bag_outlined,
        title: 'Paket di toko',
        subtitle: '${store.bagCount} Surprise Bag aktif · kelola di modul '
            'Surprise Bag',
        onTap: _busy ? null : _openSurpriseBag,
      ),
      MerchantActionTile(
        icon: store.isActive
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,
        title: store.isActive ? 'Nonaktifkan toko' : 'Aktifkan toko',
        subtitle: store.isActive
            ? 'Sembunyikan sementara dari direktori'
            : 'Tampilkan lagi di direktori',
        onTap: _busy ? null : _toggleActive,
      ),
      MerchantActionTile(
        icon: Icons.delete_outline,
        title: 'Hapus toko',
        subtitle: 'Hapus profil toko secara permanen',
        danger: true,
        onTap: _busy ? null : () => _confirmDelete(store),
      ),
    ];
  }
}
