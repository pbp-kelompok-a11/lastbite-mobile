import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../core/api_config.dart';
import '../../modules/merchant_store/models/merchant_store.dart';
import '../../modules/merchant_store/services/merchant_store_api.dart';
import '../models/featured_bag.dart';

/// Kesalahan data Beranda dengan pesan yang siap ditampilkan.
class HomeApiException implements Exception {
  const HomeApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Ringkasan untuk Beranda Merchant.
class MerchantHomeSummary {
  const MerchantHomeSummary({required this.store, this.pendingOrders});

  /// null berarti merchant belum membuat profil toko.
  final MerchantStore? store;

  /// Jumlah reservasi berstatus pending. null jika data pesanan gagal dimuat.
  final int? pendingOrders;
}

/// Mengambil data yang ditampilkan di Beranda.
class HomeApi {
  const HomeApi(this._request);

  final CookieRequest _request;

  static const _timeout = Duration(seconds: 15);

  /// GET /api/surprise-bags/ lalu ambil [limit] paket dengan stok terbanyak.
  Future<List<FeaturedBag>> fetchFeaturedBags({int limit = 3}) async {
    final response = await _request
        .get(ApiConfig.url('/api/surprise-bags/'))
        .timeout(_timeout);

    if (response is! List) {
      throw const HomeApiException('Paket pilihan belum bisa dimuat.');
    }
    final bags = response
        .whereType<Map<String, dynamic>>()
        .map(FeaturedBag.fromJson)
        .where((bag) => bag.stock > 0)
        .toList()
      ..sort((a, b) => b.stock.compareTo(a.stock));
    return bags.take(limit).toList();
  }

  /// Toko milik merchant (GET /api/merchant-stores/my/) dan jumlah
  /// reservasi yang menunggu persiapan (GET /api/orders/).
  Future<MerchantHomeSummary> fetchMerchantSummary() async {
    final store = await MerchantStoreApi(_request).fetchMyStore();

    int? pending;
    try {
      final orders = await _request
          .get(ApiConfig.url('/api/orders/'))
          .timeout(_timeout);
      if (orders is List) {
        pending = orders
            .whereType<Map>()
            .where((order) => order['status'] == 'pending')
            .length;
      }
    } catch (_) {
      // Data pesanan milik modul Order; jika gagal, Beranda tetap tampil.
    }
    return MerchantHomeSummary(store: store, pendingOrders: pending);
  }
}