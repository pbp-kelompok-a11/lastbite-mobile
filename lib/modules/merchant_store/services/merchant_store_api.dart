import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/api_config.dart';
import '../models/merchant_store.dart';
import '../models/store_wishlist.dart';

/// Kesalahan dari API Merchant Store dengan pesan yang siap ditampilkan.
class MerchantStoreApiException implements Exception {
  const MerchantStoreApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Titik lokasi pencarian toko.
class SearchLocation {
  const SearchLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
  });

  /// Titik awal sama dengan peta di website: kampus UI Depok.
  static const kampusUi = SearchLocation(
    latitude: -6.3628,
    longitude: 106.8272,
    label: 'Kampus UI, Depok',
  );

  final double latitude;
  final double longitude;
  final String label;

  /// Titik yang sama (label boleh berbeda).
  bool isSameAs(SearchLocation other) {
    return latitude == other.latitude && longitude == other.longitude;
  }
}

/// Mengambil data modul Merchant Store melalui [CookieRequest]
/// yang dipakai bersama aplikasi (membawa cookie sesi login).
class MerchantStoreApi {
  const MerchantStoreApi(this._request);

  final CookieRequest _request;

  static const _timeout = Duration(seconds: 15);
  static const _basePath = '/api/merchant-stores/';

  /// GET /api/merchant-stores/?q=&lat=&lng=&radius=&open=1
  Future<List<MerchantStore>> fetchStores({
    String query = '',
    SearchLocation? location,
    int? radiusKm,
    bool openOnly = false,
  }) async {
    final response = await _request
        .get(_url(_basePath, {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          ..._locationQuery(location),
          if (location != null && radiusKm != null) 'radius': '$radiusKm',
          if (openOnly) 'open': '1',
        }))
        .timeout(_timeout);

    if (response is List) {
      return response
          .whereType<Map<String, dynamic>>()
          .map(MerchantStore.fromJson)
          .toList();
    }
    throw _failure(response, 'Daftar toko gagal dimuat.');
  }

  /// GET /api/merchant-stores/{id}/?lat=&lng=
  Future<MerchantStore> fetchStoreDetail(
    int id, {
    SearchLocation? location,
  }) async {
    final response = await _request
        .get(_url('$_basePath$id/', _locationQuery(location)))
        .timeout(_timeout);

    if (response is Map<String, dynamic> && response['id'] is int) {
      return MerchantStore.fromJson(response);
    }
    throw _failure(response, 'Detail toko gagal dimuat.');
  }

  /// POST /api/merchant-stores/{id}/wishlist/ (khusus customer).
  /// Menyimpan toko jika belum ada di Wishlist, menghapusnya jika sudah ada.
  Future<({bool wishlisted, String message})> toggleWishlist(int storeId) async {
    final response = await _request
        .postJson(
          ApiConfig.url('$_basePath$storeId/wishlist/'),
          jsonEncode(<String, Object>{}),
        )
        .timeout(_timeout);

    if (response is Map && response['wishlisted'] is bool) {
      return (
        wishlisted: response['wishlisted'] as bool,
        message: response['message'] as String? ?? '',
      );
    }
    throw _failure(response, 'Wishlist gagal diperbarui.');
  }

  /// GET /api/merchant-stores/wishlist/?lat=&lng= (khusus customer).
  Future<StoreWishlist> fetchWishlist({SearchLocation? location}) async {
    final response = await _request
        .get(_url('${_basePath}wishlist/', _locationQuery(location)))
        .timeout(_timeout);

    if (response is Map<String, dynamic> && response['stores'] is List) {
      return StoreWishlist.fromJson(response);
    }
    throw _failure(response, 'Wishlist gagal dimuat.');
  }

  /// GET /api/merchant-stores/geocode/?q=alamat
  /// Django meneruskan alamat ke Nominatim (OpenStreetMap)
  /// dan mengembalikan {lat, lng, display_name}.
  Future<SearchLocation> geocode(String address) async {
    final query = address.trim();
    final response = await _request
        .get(_url('${_basePath}geocode/', {'q': query}))
        .timeout(_timeout);

    if (response is Map && response['lat'] is num && response['lng'] is num) {
      final name = response['display_name'];
      return SearchLocation(
        latitude: (response['lat'] as num).toDouble(),
        longitude: (response['lng'] as num).toDouble(),
        label: shortPlaceName(name is String ? name : '', fallback: query),
      );
    }
    throw _failure(response, 'Alamat gagal dicari. Coba lagi.');
  }

  Map<String, String> _locationQuery(SearchLocation? location) {
    if (location == null) return const {};
    return {
      'lat': '${location.latitude}',
      'lng': '${location.longitude}',
    };
  }

  String _url(String path, Map<String, String> query) {
    final uri = Uri.parse(ApiConfig.url(path));
    return query.isEmpty
        ? uri.toString()
        : uri.replace(queryParameters: query).toString();
  }

  /// CookieRequest tetap mengembalikan isi JSON walau status HTTP gagal,
  /// jadi pesan `detail` dari Django diteruskan ke pengguna.
  MerchantStoreApiException _failure(Object? response, String fallback) {
    if (response is Map && response['detail'] is String) {
      return MerchantStoreApiException(response['detail'] as String);
    }
    return MerchantStoreApiException(fallback);
  }
}

/// Nama tempat dari Nominatim sangat panjang, misalnya
/// "Jalan Margonda Raya, Pondok Cina, Beji, Depok, Jawa Barat, 16424, Indonesia".
/// Ambil tiga bagian pertama saja: "Jalan Margonda Raya, Pondok Cina, Beji".
String shortPlaceName(String displayName, {required String fallback}) {
  final parts = displayName
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .take(3)
      .toList();
  return parts.isEmpty ? fallback : parts.join(', ');
}