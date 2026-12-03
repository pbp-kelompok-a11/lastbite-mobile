import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/api_config.dart';
import '../models/community_feed.dart';

/// Mengambil feed Django melalui [CookieRequest] yang dipakai bersama aplikasi.
class CommunityApi {
  const CommunityApi(this._request);

  final CookieRequest _request;

  Future<CommunityFeedPage> fetchFeed({
    required CommunityFeedFilters filters,
    required String search,
    required int page,
  }) async {
    final type = filters.type;
    final url = Uri.parse(ApiConfig.url('/api/community/feed/')).replace(
      queryParameters: {
        'post_type': type.value,
        'sort': filters.sort.value,
        'page': '$page',
        if (search.isNotEmpty) 'q': search,
        if (filters.personalOnly && type == CommunityFeedType.all) 'mine': '1',
        if (filters.personalOnly && type == CommunityFeedType.foodHack)
          'liked': '1',
        if (type == CommunityFeedType.review && filters.rating != 0)
          'rating': '${filters.rating}',
      },
    );
    final response =
        await _request.get(url.toString()).timeout(const Duration(seconds: 10));
    // CookieRequest juga mengembalikan JSON dari status HTTP gagal.
    if (response is! Map<String, dynamic> || response['results'] is! List) {
      throw const FormatException('Respons feed Community tidak valid.');
    }
    return CommunityFeedPage.fromJson(response);
  }
}
