import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../models/merchant_store.dart';
import '../services/merchant_store_api.dart';
import '../widgets/bag_card.dart';
import '../widgets/merchant_app_bar.dart';
import '../widgets/merchant_status.dart';
import '../widgets/merchant_styles.dart';
import '../widgets/store_photo.dart';

/// Detail toko: foto, alamat, jam buka, kontak, dan Surprise Bag tersedia.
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
    });
    try {
      await result;
    } catch (_) {
      // Kegagalan ditampilkan oleh FutureBuilder dari Future yang sama.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MerchantStyles.cream,
      appBar: buildMerchantAppBar(context),
      drawer: const AppDrawer(currentId: 'merchant_store'),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: MerchantStyles.maxWidth),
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
                            : _buildDetail(store),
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

  List<Widget> _buildDetail(MerchantStore store) {
    final distance = store.distanceKm;
    final hoursRange = '${MerchantFormat.time(store.openingTime)}'
        '–${MerchantFormat.time(store.closingTime)}';
    final contact = [
      if (store.phone.isNotEmpty) store.phone,
      if (store.businessEmail.isNotEmpty) store.businessEmail,
    ].join(' · ');
    final rating = store.rating;

    return [
      Text(
        store.name,
        style: MerchantStyles.heading.copyWith(fontSize: 34, height: 1.1),
      ),
      if (store.description.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(
          store.description,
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

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
        ],
      ),
    );
  }
}