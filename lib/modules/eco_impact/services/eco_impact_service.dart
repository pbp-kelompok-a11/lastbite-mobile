import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/api_config.dart';
import '../models/impact_log.dart';
import '../models/impact_summary.dart';

/// Exception khusus modul Eco Impact untuk menyampaikan pesan error dari server
/// dengan bahasa yang mudah dipahami pengguna.
class EcoImpactException implements Exception {
  final String message;
  const EcoImpactException(this.message);

  @override
  String toString() => message;
}

/// Service penghubung aplikasi Flutter dengan endpoint DRF Eco Impact di Django.
/// Memakai CookieRequest agar setiap request membawa cookie sesi login pengguna.
class EcoImpactService {
  final CookieRequest request;

  const EcoImpactService(this.request);

  /// Mengekstrak pesan error yang paling relevan dari response gagal DRF.
  String _extractErrorMessage(dynamic response, String fallback) {
    if (response is Map) {
      if (response['detail'] != null) {
        return response['detail'].toString();
      }
      for (final value in response.values) {
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }
        if (value is String && value.isNotEmpty) {
          return value;
        }
      }
    }
    return fallback;
  }

  /// Mengambil ringkasan metrik, tren 6 bulan, dan level gamifikasi sesuai periode ('weekly'/'monthly').
  Future<ImpactSummary> fetchSummary({String period = 'monthly'}) async {
    final response = await request.get(
      ApiConfig.url('/api/eco-impact/summary/?period=$period'),
    );

    if (response is Map<String, dynamic>) {
      // Jika response tidak punya total_food_kg dan berisi detail, berarti error (misal 403)
      if (!response.containsKey('total_food_kg') &&
          response.containsKey('detail')) {
        throw EcoImpactException(response['detail'].toString());
      }
      return ImpactSummary.fromJson(response);
    }
    throw const EcoImpactException('Gagal memuat ringkasan Eco Impact.');
  }

  /// Mengambil daftar riwayat log dampak pengguna berdasarkan periode waktu.
  Future<List<ImpactLog>> fetchLogs({String period = 'monthly'}) async {
    final response = await request.get(
      ApiConfig.url('/api/eco-impact/logs/?period=$period'),
    );

    // DRF ListAPIView dapat mengembalikan List langsung atau Map berpaginasi ('results')
    if (response is List) {
      return response
          .whereType<Map<String, dynamic>>()
          .map(ImpactLog.fromJson)
          .toList();
    }
    if (response is Map<String, dynamic>) {
      if (response['results'] is List) {
        return (response['results'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ImpactLog.fromJson)
            .toList();
      }
      throw EcoImpactException(
        _extractErrorMessage(response, 'Gagal memuat riwayat dampak.'),
      );
    }
    throw const EcoImpactException('Format data riwayat dampak tidak valid.');
  }
}