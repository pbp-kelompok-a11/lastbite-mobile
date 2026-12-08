import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/api_config.dart';
import '../models/bag_form_data.dart';
import '../models/catalog_filters.dart';
import '../models/surprise_bag.dart';

/// Kesalahan dari API Surprise Bag dengan pesan yang siap ditampilkan
/// (SnackBar / Dialog).
class SurpriseBagApiException implements Exception {
  const SurpriseBagApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Isian form ditolak server. [fieldErrors] berisi pesan per kolom,
/// misalnya {'discounted_price': 'Diskon harus di antara 30–50% ...'}.
class SurpriseBagFormException extends SurpriseBagApiException {
  SurpriseBagFormException(this.fieldErrors) : super(_summary(fieldErrors));

  final Map<String, String> fieldErrors;

  /// Satu error (misalnya stok negatif) langsung ditampilkan apa adanya.
  static String _summary(Map<String, String> errors) {
    return errors['detail'] ??
        errors['__all__'] ??
        (errors.length == 1
            ? errors.values.first
            : 'Periksa kembali isian yang ditandai merah.');
  }
}

/// Hasil create / edit / stok / toggle: data paket terbaru + pesan sukses.
class BagSaveResult {
  const BagSaveResult({required this.bag, required this.message});

  final SurpriseBag bag;
  final String message;
}

/// Hasil hapus. Paket yang sudah punya pesanan dinonaktifkan, bukan dihapus.
class BagDeleteResult {
  const BagDeleteResult({
    required this.deleted,
    required this.deactivated,
    required this.message,
  });

  final bool deleted;
  final bool deactivated;
  final String message;
}

/// Semua request modul Surprise Bag. Memakai [CookieRequest] bersama
/// aplikasi sehingga cookie sesi login ikut terkirim.
class SurpriseBagApi {
  const SurpriseBagApi(this._request);

  final CookieRequest _request;

  static const _timeout = Duration(seconds: 15);
  static const _basePath = '/api/surprise-bags/';

  // ---------------- Read (Guest, Customer, Merchant) ----------------

  /// GET /api/surprise-bags/catalog/?q=&category=&min_price=&max_price=&stock=&sort=&page=
  Future<SurpriseBagPage> fetchCatalog({
    CatalogFilters filters = const CatalogFilters(),
    int page = 1,
  }) async {
    final response = await _request
        .get(_url('${_basePath}catalog/', {
          ...filters.toQuery(),
          if (page > 1) 'page': '$page',
        }))
        .timeout(_timeout);

    if (response is Map<String, dynamic> && response['results'] is List) {
      return SurpriseBagPage.fromJson(response);
    }
    throw _failure(response, 'Katalog Surprise Bag gagal dimuat.');
  }

  /// GET /api/surprise-bags/options/
  Future<BagOptions> fetchOptions() async {
    final response =
        await _request.get(ApiConfig.url('${_basePath}options/')).timeout(_timeout);

    if (response is Map<String, dynamic> && response['categories'] is List) {
      return BagOptions.fromJson(response);
    }
    throw _failure(response, 'Pilihan kategori gagal dimuat.');
  }

  /// GET /api/surprise-bags/{id}/
  Future<SurpriseBag> fetchDetail(String id) async {
    final response =
        await _request.get(ApiConfig.url('$_basePath$id/')).timeout(_timeout);

    if (response is Map<String, dynamic> && response['id'] is String) {
      return SurpriseBag.fromJson(response);
    }
    throw _failure(response, 'Detail Surprise Bag gagal dimuat.');
  }

  // ---------------- Wishlist (Customer) ----------------

  /// POST /api/surprise-bags/{id}/wishlist/ : simpan jika belum, hapus jika sudah.
  Future<({bool wishlisted, String message})> toggleWishlist(String id) async {
    final response = await _post('$_basePath$id/wishlist/', const {});

    if (response is Map && response['wishlisted'] is bool) {
      return (
        wishlisted: response['wishlisted'] as bool,
        message: response['message'] as String? ?? '',
      );
    }
    throw _failure(response, 'Wishlist gagal diperbarui.');
  }

  // ---------------- Kelola paket (Merchant pemilik) ----------------

  /// GET /api/surprise-bags/mine/?status=all|active|inactive
  Future<List<SurpriseBag>> fetchMyBags({String status = 'all'}) async {
    final response = await _request
        .get(_url('${_basePath}mine/', {if (status != 'all') 'status': status}))
        .timeout(_timeout);

    if (response is List) {
      return response
          .whereType<Map<String, dynamic>>()
          .map(SurpriseBag.fromJson)
          .toList();
    }
    throw _failure(response, 'Daftar paketmu gagal dimuat.');
  }

  /// POST /api/surprise-bags/
  Future<BagSaveResult> createBag(BagFormData data) {
    return _save(_basePath, data.toJson(), 'Surprise Bag gagal dibuat.');
  }

  /// POST /api/surprise-bags/{id}/edit/
  Future<BagSaveResult> updateBag(String id, BagFormData data) {
    return _save(
      '$_basePath$id/edit/',
      data.toJson(),
      'Perubahan Surprise Bag gagal disimpan.',
    );
  }

  /// POST /api/surprise-bags/{id}/stock/ dengan {"delta": n} atau {"stock": n}.
  Future<BagSaveResult> updateStock(String id, {int? delta, int? stock}) {
    assert((delta == null) != (stock == null), 'Isi salah satu: delta atau stock');
    return _save(
      '$_basePath$id/stock/',
      {if (delta != null) 'delta': delta, if (stock != null) 'stock': stock},
      'Stok gagal diperbarui.',
    );
  }

  /// POST /api/surprise-bags/{id}/toggle-active/ {"is_active": bool}
  Future<BagSaveResult> setActive(String id, bool isActive) {
    return _save(
      '$_basePath$id/toggle-active/',
      {'is_active': isActive},
      'Status paket gagal diubah.',
    );
  }

  /// POST /api/surprise-bags/{id}/delete/
  Future<BagDeleteResult> deleteBag(String id) async {
    final response = await _post('$_basePath$id/delete/', const {});

    if (response is Map && response['deleted'] is bool) {
      return BagDeleteResult(
        deleted: response['deleted'] as bool,
        deactivated: response['deactivated'] as bool? ?? false,
        message: response['message'] as String? ?? '',
      );
    }
    throw _failure(response, 'Surprise Bag gagal dihapus.');
  }

  // ---------------- Helper ----------------

  Future<BagSaveResult> _save(
    String path,
    Map<String, Object> body,
    String fallback,
  ) async {
    final response = await _post(path, body);

    if (response is Map && response['bag'] is Map) {
      return BagSaveResult(
        bag: SurpriseBag.fromJson(
          Map<String, dynamic>.from(response['bag'] as Map),
        ),
        message: response['message'] as String? ?? '',
      );
    }
    throw _formFailure(response, fallback);
  }

  /// Semua penulisan memakai postJson: server hanya menerima application/json.
  Future<dynamic> _post(String path, Map<String, Object> body) {
    return _request
        .postJson(ApiConfig.url(path), jsonEncode(body))
        .timeout(_timeout);
  }

  String _url(String path, Map<String, String> query) {
    final uri = Uri.parse(ApiConfig.url(path));
    return query.isEmpty
        ? uri.toString()
        : uri.replace(queryParameters: query).toString();
  }

  /// CookieRequest tetap mengembalikan isi JSON walau status HTTP gagal,
  /// jadi pesan `detail` dari Django (403/404) diteruskan ke pengguna.
  SurpriseBagApiException _failure(Object? response, String fallback) {
    if (response is Map && response['detail'] is String) {
      return SurpriseBagApiException(response['detail'] as String);
    }
    return SurpriseBagApiException(fallback);
  }

  /// Kesalahan validasi DRF berbentuk {"kolom": ["pesan", ...]}.
  SurpriseBagApiException _formFailure(Object? response, String fallback) {
    if (response is Map && response['detail'] is! String) {
      final fieldErrors = <String, String>{};
      response.forEach((key, value) {
        if (value is List && value.isNotEmpty) {
          fieldErrors['$key'] = '${value.first}';
        } else if (value is String) {
          fieldErrors['$key'] = value;
        }
      });
      if (fieldErrors.isNotEmpty) return SurpriseBagFormException(fieldErrors);
    }
    return _failure(response, fallback);
  }
}