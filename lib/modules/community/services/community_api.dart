import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/api_config.dart';
import '../models/community_models.dart';

/// Mengambil feed Django melalui [CookieRequest] yang dipakai bersama aplikasi.
class CommunityApi {
  const CommunityApi(this._request);

  final CookieRequest _request;

  Future<List<FoodHack>> fetchFoodHacks() {
    return _fetchList('/api/community/food-hacks/', FoodHack.fromJson);
  }

  Future<List<VerifiedReview>> fetchReviews() {
    return _fetchList('/api/community/reviews/', VerifiedReview.fromJson);
  }

  Future<List<T>> _fetchList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final response = await _request
        .get(ApiConfig.url(path))
        .timeout(const Duration(seconds: 10));
    // Kedua endpoint mengembalikan array. Objek error JSON perlu masuk ke
    // penanganan gagal supaya pengguna bisa mencoba lagi.
    if (response is! List<dynamic>) {
      throw FormatException('Respons Community harus berupa daftar JSON', path);
    }
    return response.cast<Map<String, dynamic>>().map(fromJson).toList();
  }
}
