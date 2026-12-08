import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/app_navigator.dart';
import '../../../widgets/app_bottom_nav.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../../merchant_store/screens/manage_store_page.dart';
import '../models/surprise_bag.dart';
import '../services/surprise_bag_api.dart';
import '../widgets/bag_status.dart';
import '../widgets/bag_styles.dart';
import '../widgets/my_bag_tile.dart';
import 'bag_detail_page.dart';
import 'bag_form_page.dart';
import 'surprise_bag_page.dart';

/// Filter status di My Bags. [value] dikirim ke `?status=`.
enum BagStatusFilter {
  all('all', 'Semua'),
  active('active', 'Aktif'),
  inactive('inactive', 'Nonaktif');

  const BagStatusFilter(this.value, this.label);

  final String value;
  final String label;
}

/// My Bags (khusus Merchant): daftar paket milik toko, ubah stok,
/// tampilkan/sembunyikan dari katalog, dan hapus.
class MyBagsPage extends StatefulWidget {
  const MyBagsPage({super.key});

  @override
  State<MyBagsPage> createState() => _MyBagsPageState();
}

class _MyBagsPageState extends State<MyBagsPage> {
  late final SurpriseBagApi _api;
  BagStatusFilter _filter = BagStatusFilter.all;

  final List<SurpriseBag> _bags = [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  /// Jumlah permintaan stok yang belum dijawab per paket. Data stok dari
  /// server baru dipakai saat semua permintaan paket itu selesai, supaya
  /// angka tidak "melompat" ketika tombol +/− ditekan cepat berkali-kali.
  final Map<String, int> _stockPending = {};
  final Set<String> _activePending = {};
  final Set<String> _deleting = {};

  @override
  void initState() {
    super.initState();
    _api = SurpriseBagApi(context.read<CookieRequest>());
    _fetch();
  }

  // ---------------- Data ----------------

  Future<void> _fetch() async {
    final requestId = ++_requestId;
    try {
      final bags = await _api.fetchMyBags(status: _filter.value);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _bags
          ..clear()
          ..addAll(bags);
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = _messageOf(error, 'Daftar paketmu gagal dimuat.');
      });
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetch();
  }

  void _setFilter(BagStatusFilter filter) {
    if (filter == _filter) return;
    _filter = filter;
    _reload();
  }

  void _replace(String id, SurpriseBag Function(SurpriseBag) update) {
    if (!mounted) return;
    final index = _bags.indexWhere((bag) => bag.id == id);
    if (index == -1) return;
    setState(() => _bags[index] = update(_bags[index]));
  }

  // ---------------- Aksi ----------------

  /// Optimistic: angka stok langsung berubah, dikembalikan jika gagal.
  Future<void> _changeStock(SurpriseBag bag, int delta) async {
    final id = bag.id;
    _replace(id, (current) => current.copyWith(stock: current.stock + delta));
    _stockPending[id] = (_stockPending[id] ?? 0) + 1;
    try {
      final result = await _api.updateStock(id, delta: delta);
      if (!mounted) return;
      _stockPending[id] = _stockPending[id]! - 1;
      if (_stockPending[id] == 0) {
        _replace(id, (current) => current.copyWith(stock: result.bag.stock));
      }
    } catch (error) {
      if (!mounted) return;
      _stockPending[id] = _stockPending[id]! - 1;
      _replace(id, (current) => current.copyWith(stock: current.stock - delta));
      _showMessage(_messageOf(error, 'Stok gagal diperbarui.'));
    }
  }

  /// Optimistic: saklar langsung berubah, dikembalikan jika gagal.
  Future<void> _setActive(SurpriseBag bag, bool isActive) async {
    final id = bag.id;
    if (!_activePending.add(id)) return;
    _replace(id, (current) => current.copyWith(isActive: isActive));
    try {
      final result = await _api.setActive(id, isActive);
      if (!mounted) return;
      _replace(
        id,
        (current) => current.copyWith(isActive: result.bag.isActive),
      );
      _showMessage(result.message);
    } catch (error) {
      if (!mounted) return;
      _replace(id, (current) => current.copyWith(isActive: !isActive));
      _showMessage(_messageOf(error, 'Status paket gagal diubah.'));
    } finally {
      _activePending.remove(id);
    }
  }

  /// Hapus permanen butuh konfirmasi dan menunggu jawaban server
  /// (tidak optimistic karena tidak bisa dibatalkan).
  Future<void> _delete(SurpriseBag bag) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus paket?'),
        content: Text(
          '"${bag.name}" akan dihapus permanen. Jika paket sudah pernah '
          'dipesan, paket hanya dinonaktifkan agar riwayat pesanan tetap ada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BagStyles.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting.add(bag.id));
    try {
      final result = await _api.deleteBag(bag.id);
      if (!mounted) return;
      if (result.deleted) {
        setState(() => _bags.removeWhere((item) => item.id == bag.id));
      } else if (result.deactivated) {
        _replace(bag.id, (current) => current.copyWith(isActive: false));
      }
      _showMessage(result.message);
    } catch (error) {
      if (mounted) _showMessage(_messageOf(error, 'Paket gagal dihapus.'));
    } finally {
      if (mounted) setState(() => _deleting.remove(bag.id));
    }
  }

  /// Buka form Tambah ([bag] null) atau Edit. Hasilnya langsung dipasang
  /// di daftar tanpa memuat ulang semuanya.
  Future<void> _openForm([SurpriseBag? bag]) async {
    final result = await Navigator.of(context).push<BagSaveResult>(
      MaterialPageRoute(builder: (_) => BagFormPage(bag: bag)),
    );
    if (result == null || !mounted) return;
    _showMessage(result.message);
    if (_loading || _error != null) {
      _reload();
      return;
    }
    final saved = result.bag;
    final fitsFilter = switch (_filter) {
      BagStatusFilter.all => true,
      BagStatusFilter.active => saved.isActive,
      BagStatusFilter.inactive => !saved.isActive,
    };
    setState(() {
      final index = _bags.indexWhere((item) => item.id == saved.id);
      if (index == -1) {
        if (fitsFilter) _bags.insert(0, saved);
      } else if (fitsFilter) {
        _bags[index] = saved;
      } else {
        _bags.removeAt(index);
      }
    });
  }

  void _openDetail(SurpriseBag bag) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BagDetailPage(
          bagId: bag.id,
          initial: bag,
          onChanged: (updated) => _replace(updated.id, (_) => updated),
        ),
      ),
    );
  }

  void _openManageStore() {
    AppNavigator.openPage(
      Navigator.of(context),
      id: AppBottomNav.manageStoreId,
      builder: (_) => const ManageStorePage(),
    );
  }

  void _openCatalog() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const BagCatalogPage()),
    );
  }

  void _showMessage(String message) {
    if (message.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _messageOf(Object error, String fallback) =>
      error is SurpriseBagApiException ? error.message : fallback;

  // ---------------- Tampilan ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BagStyles.cream,
      appBar: const AppHeader(title: 'Surprise Bag'),
      drawer: const AppDrawer(currentId: 'surprise_bag'),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('my-bags-add'),
        onPressed: () => _openForm(),
        backgroundColor: BagStyles.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Surprise Bag'),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: BagStyles.maxWidth),
            child: RefreshIndicator(
              color: BagStyles.green,
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  BagStyles.horizontalPadding,
                  16,
                  BagStyles.horizontalPadding,
                  // Ruang untuk tombol "Tambah Surprise Bag" agar
                  // tidak menutupi tautan paling bawah.
                  96,
                ),
                children: [
                  Text(
                    'My Bags',
                    style:
                        BagStyles.heading.copyWith(fontSize: 34, height: 1.1),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kelola paket surplus milik tokomu.',
                    style: BagStyles.body.copyWith(color: BagStyles.muted),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final filter in BagStatusFilter.values)
                        BagPill(
                          label: filter.label,
                          selected: filter == _filter,
                          onTap: () => _setFilter(filter),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ..._buildList(),
                  const SizedBox(height: 8),
                  _LinkTile(
                    icon: Icons.storefront_outlined,
                    title: 'Kelola toko',
                    subtitle: 'Atur profil, jam buka, dan lokasi toko',
                    onTap: _openManageStore,
                  ),
                  const SizedBox(height: 8),
                  _LinkTile(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Lihat katalog',
                    subtitle: 'Lihat tampilan paket seperti pembeli',
                    onTap: _openCatalog,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildList() {
    if (_loading) {
      return const [BagStatusBox.loading(label: 'Memuat paketmu')];
    }
    final error = _error;
    if (error != null) {
      return [
        BagStatusBox.message(
          error,
          icon: Icons.wifi_off_outlined,
          onRetry: _reload,
        ),
      ];
    }
    if (_bags.isEmpty) {
      return [
        BagStatusBox.message(switch (_filter) {
          BagStatusFilter.all =>
            'Belum ada Surprise Bag. Paket yang kamu buat akan muncul di sini.',
          BagStatusFilter.active => 'Tidak ada paket aktif.',
          BagStatusFilter.inactive => 'Tidak ada paket nonaktif.',
        }),
      ];
    }
    return [
      for (final bag in _bags)
        MyBagTile(
          key: ValueKey(bag.id),
          bag: bag,
          busy: _deleting.contains(bag.id),
          onTap: () => _openDetail(bag),
          onStockDelta: (delta) => _changeStock(bag, delta),
          onActiveChanged: (value) => _setActive(bag, value),
          onEdit: () => _openForm(bag),
          onDelete: () => _delete(bag),
        ),
    ];
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BagStyles.pill,
      borderRadius: BagStyles.cardRadius,
      child: ListTile(
        shape: const RoundedRectangleBorder(borderRadius: BagStyles.cardRadius),
        leading: Icon(icon, color: BagStyles.ink),
        title: Text(
          title,
          style: BagStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: BagStyles.body.copyWith(color: BagStyles.muted, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, color: BagStyles.ink),
        onTap: onTap,
      ),
    );
  }
}
