import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/api_config.dart';
import '../models/merchant_store.dart';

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
    double? radiusKm,
    bool openOnly = false,
  }) async {
    final response = await _request
        .get(_url(_basePath, {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (location != null) ...{
            'lat': '${location.latitude}',
            'lng': '${location.longitude}',
          },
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
        .get(_url('$_basePath$id/', {
          if (location != null) ...{
            'lat': '${location.latitude}',
            'lng': '${location.longitude}',
          },
        }))
        .timeout(_timeout);

    if (response is Map<String, dynamic> && response['id'] is int) {
      return MerchantStore.fromJson(response);
    }
    throw _failure(response, 'Detail toko gagal dimuat.');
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