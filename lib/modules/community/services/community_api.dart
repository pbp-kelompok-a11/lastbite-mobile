import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/api_config.dart';
import '../models/community_feed.dart';
import '../models/community_form_data.dart';
import '../models/community_models.dart';
import '../models/food_hack_comment.dart';

class FoodHackNotFound implements Exception {
  const FoodHackNotFound();
}

class VerifiedReviewNotFound implements Exception {
  const VerifiedReviewNotFound();
}

class ReviewReplyFailure implements Exception {
  const ReviewReplyFailure(this.message);

  final String message;
}

// Pesan bisa muncul di kolom tertentu atau berlaku untuk seluruh form ulasan.
class ReviewCreationFailure implements Exception {
  const ReviewCreationFailure(
      {this.order, this.rating, this.content, this.message});

  final String? order;
  final String? rating;
  final String? content;
  final String? message;
}

class FoodHackCommentNotFound implements Exception {
  const FoodHackCommentNotFound();
}

class FoodHackMutationFailure implements Exception {
  const FoodHackMutationFailure({this.title, this.content, this.message});

  final String? title;
  final String? content;
  final String? message;
}

/// Semua request Community memakai sesi login yang sama lewat [CookieRequest].
class CommunityApi {
  const CommunityApi(this._request);

  // Batasi waktu tunggu GET sampai 10 detik dan POST sampai 15 detik.
  // Kalau waktunya habis, proses di server mungkin masih berjalan.
  static const _readTimeout = Duration(seconds: 10);
  static const _writeTimeout = Duration(seconds: 15);

  final CookieRequest _request;

  // Semua GET memakai sesi login yang sama dengan halaman lain di aplikasi.
  Future<Object?> _get(String path, {Map<String, String>? queryParameters}) {
    var url = ApiConfig.url(path);
    if (queryParameters != null) {
      // Uri menjaga tanda & di kata kunci supaya nggak terbaca sebagai pemisah filter.
      url = Uri.parse(url).replace(queryParameters: queryParameters).toString();
    }
    return _request.get(url).timeout(_readTimeout);
  }

  // toJson() menghasilkan Map, lalu jsonEncode mengubah Map itu jadi teks JSON.
  // Gunakan langsung hasil CookieRequest karena JSON balasannya sudah dibaca.
  Future<Object?> _post(String path, Map<String, Object> fields) {
    return _request
        .postJson(ApiConfig.url(path), jsonEncode(fields))
        .timeout(_writeTimeout);
  }

  Future<int> createFoodHack(FoodHackFormData data) {
    return _mutateFoodHack('/api/community/food-hacks/', data.toJson());
  }

  Future<int> updateFoodHack(int id, FoodHackFormData data) {
    return _mutateFoodHack(
      '/api/community/food-hacks/$id/edit/',
      data.toJson(),
    );
  }

  Future<void> deleteFoodHack(int id) async {
    await _mutateFoodHack('/api/community/food-hacks/$id/delete/', {});
  }

  Future<LikeStatus> toggleFoodHackUpvote(int id) async {
    final response =
        await _postFoodHack('/api/community/food-hacks/$id/upvote/', {});
    final count = response['upvote_count'];
    final hasUpvoted = response['has_upvoted'];
    // Cocokkan ID di respons dengan ID postingan yang disukai.
    if (response['post_id'] == id &&
        count is int &&
        count >= 0 &&
        hasUpvoted is bool) {
      return LikeStatus(count: count, hasLiked: hasUpvoted);
    }
    throw _mutationFailure(response);
  }

  Future<FoodHackCommentList> fetchFoodHackComments(int id) async {
    final response = await _get('/api/community/food-hacks/$id/comments/');
    return FoodHackCommentList.fromJson(_foodHackResponse(response));
  }

  // Kirim parent_id hanya saat membalas komentar.
  Future<int> createFoodHackComment(int id, String content, {int? parentId}) {
    return _mutateComment(
      '/api/community/food-hacks/$id/comments/',
      {'content': content, if (parentId != null) 'parent_id': parentId},
    );
  }

  Future<int> updateFoodHackComment(int id, int commentId, String content) {
    return _mutateComment(
      '/api/community/food-hacks/$id/comments/$commentId/edit/',
      {'content': content},
      expectedId: commentId,
    );
  }

  Future<int> deleteFoodHackComment(int id, int commentId) {
    return _mutateComment(
      '/api/community/food-hacks/$id/comments/$commentId/delete/',
      {},
      expectedId: commentId,
    );
  }

  Future<LikeStatus> toggleFoodHackCommentLike(
    int id,
    int commentId,
  ) async {
    final response = await _postComment(
      '/api/community/food-hacks/$id/comments/$commentId/like/',
      {},
    );
    final count = response['like_count'];
    final hasLiked = response['has_liked'];
    // Cek ID dan jumlah suka dulu supaya angka di komentar lain nggak ikut berubah.
    if (response['comment_id'] == commentId &&
        count is int &&
        count >= 0 &&
        hasLiked is bool) {
      return LikeStatus(count: count, hasLiked: hasLiked);
    }
    throw _mutationFailure(response);
  }

  // Ambil jumlah komentar terbaru setelah membuat, mengedit, atau menghapus komentar.
  // Cocokkan ID dari Django dengan ID komentar yang diedit atau dihapus.
  Future<int> _mutateComment(
    String path,
    Map<String, Object> fields, {
    int? expectedId,
  }) async {
    final response = await _postComment(path, fields);
    final commentId = response['id'];
    final count = response['comment_count'];
    if (commentId is int &&
        commentId > 0 &&
        (expectedId == null || commentId == expectedId) &&
        count is int &&
        count >= 0) {
      return count;
    }
    throw _mutationFailure(response);
  }

  Future<Map<String, dynamic>> _postComment(
    String path,
    Map<String, Object> fields,
  ) async {
    final response = await _postFoodHack(path, fields);
    // Komentarnya bisa sudah dihapus meskipun Food Hack-nya masih ada.
    if (response['code'] == 'food_hack_comment_not_found') {
      throw const FoodHackCommentNotFound();
    }
    return response;
  }

  // Buat, edit, dan hapus Food Hack sama-sama mengembalikan ID saat berhasil.
  Future<int> _mutateFoodHack(String path, Map<String, String> fields) async {
    final response = await _postFoodHack(path, fields);
    final id = response['id'];
    if (id is int && id > 0) return id;
    throw _mutationFailure(response);
  }

  Future<Map<String, dynamic>> _postFoodHack(
      String path, Map<String, Object> fields) async {
    final response = await _post(path, fields);
    return _foodHackResponse(response);
  }

  FoodHackMutationFailure _mutationFailure(Map<String, dynamic> response) {
    return FoodHackMutationFailure(
      title: _firstError(response['title']),
      content: _firstError(response['content']),
      message:
          _firstError(response['detail']) ?? _firstError(response['__all__']),
    );
  }

  // Kadang Django mengirim satu pesan, kadang daftar pesan.
  // Kalau ada beberapa pesan untuk satu kolom, ambil yang pertama.
  String? _firstError(Object? errors) {
    if (errors is String && errors.isNotEmpty) return errors;
    if (errors is List && errors.isNotEmpty && errors.first is String) {
      return errors.first as String;
    }
    return null;
  }

  Future<FoodHackDetail> fetchFoodHackDetail(int id) async {
    final response = await _get('/api/community/food-hacks/$id/');
    return FoodHackDetail.fromJson(_foodHackResponse(response));
  }

  Future<VerifiedReviewDetail> fetchVerifiedReviewDetail(int id) async {
    final response = await _get('/api/community/reviews/$id/');
    return VerifiedReviewDetail.fromJson(_reviewResponse(response));
  }

  Future<VerifiedReviewDetail> saveMerchantReviewReply(
      int id, String content) async {
    final body =
        await _post('/api/community/reviews/$id/reply/', {'content': content});
    // Django mengirim detail ulasan yang sudah berisi balasan merchant.
    final response = _reviewResponse(body);
    if (response['id'] == id &&
        response['merchant_reply'] is Map<String, dynamic>) {
      return VerifiedReviewDetail.fromJson(response);
    }
    throw ReviewReplyFailure(
      _firstError(response['content']) ??
          _firstError(response['detail']) ??
          'Balasan gagal disimpan.',
    );
  }

  Map<String, dynamic> _reviewResponse(Object? response) {
    if (response is! Map<String, dynamic>) {
      throw const FormatException('Respons ulasan tidak valid.');
    }
    if (response['code'] == 'verified_review_not_found') {
      throw const VerifiedReviewNotFound();
    }
    return response;
  }

  Future<List<ReviewableOrder>> fetchReviewableOrders() async {
    final response = await _get('/api/community/reviewable-orders/');
    if (response is! Map<String, dynamic>) {
      throw const FormatException(
          'Respons pesanan yang bisa diulas tidak valid.');
    }
    // Daftar kosong berarti belum ada pesanan yang bisa diulas.
    // Kalau results malah nggak ada, cek pesan error dari Django.
    final results = response['results'];
    if (results is! List) {
      throw ReviewCreationFailure(message: _firstError(response['detail']));
    }
    return results
        .cast<Map<String, dynamic>>()
        .map(ReviewableOrder.fromJson)
        .toList();
  }

  // Kirim ID pesanan yang dipilih.
  // Django mengecek apakah pesanan itu masih bisa diulas.
  Future<int> createVerifiedReview(ReviewFormData data) async {
    final response = await _post('/api/community/reviews/', data.toJson());
    if (response is! Map<String, dynamic>) {
      throw const FormatException('Respons penerbitan ulasan tidak valid.');
    }
    final id = response['id'];
    if (id is int && id > 0) return id;
    final failure = ReviewCreationFailure(
      order: _firstError(response['related_order']),
      rating: _firstError(response['rating']),
      content: _firstError(response['content']),
      message:
          _firstError(response['detail']) ?? _firstError(response['__all__']),
    );
    // Anggap status penyimpanan belum pasti kalau respons nggak berisi ID atau pesan validasi.
    if (failure.order == null &&
        failure.rating == null &&
        failure.content == null &&
        failure.message == null) {
      throw const FormatException('Respons penerbitan ulasan tidak valid.');
    }
    throw failure;
  }

  Map<String, dynamic> _foodHackResponse(Object? response) {
    if (response is! Map<String, dynamic>) {
      throw const FormatException('Respons detail Food Hack tidak valid.');
    }
    // CookieRequest tetap mengembalikan isi JSON saat statusnya 404.
    // Cek code di sini.
    if (response['code'] == 'food_hack_not_found') {
      throw const FoodHackNotFound();
    }
    return response;
  }

  Future<CommunityFeedPage> fetchFeed({
    required CommunityFeedFilters filters,
    required String search,
    required int page,
  }) async {
    final type = filters.type;
    // Sesuaikan parameter tambahan dengan tab yang sedang dibuka.
    final response = await _get(
      '/api/community/feed/',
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
    // Respons error juga bisa berupa JSON.
    // Jangan sampai dianggap sebagai feed kosong.
    if (response is! Map<String, dynamic> || response['results'] is! List) {
      throw const FormatException('Respons feed Community tidak valid.');
    }
    return CommunityFeedPage.fromJson(response);
  }
}
