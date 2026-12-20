/// Food Hack dan ulasan sama-sama punya judul, isi, penulis, ID, dan tanggal.
/// Dengan sealed, Dart bisa mengecek apakah semua jenis postingan sudah ditangani di switch.
sealed class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.title,
    required this.content,
    required this.author,
    required this.createdAt,
  });

  // Cek post_type untuk memilih model yang sesuai.
  // Misalnya, rating cuma ada di ulasan.
  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    final type = json['post_type'];
    if (type == 'food_hack') return FoodHack.fromJson(json);
    if (type == 'review') return VerifiedReview.fromJson(json);
    throw const FormatException('Jenis posting Community tidak valid.');
  }

  final int id;
  final String title;
  final String content;
  final String author;
  final DateTime createdAt;
}

/// Simpan jumlah suka dan status suka pengguna untuk postingan maupun komentar.
class LikeStatus {
  const LikeStatus({required this.count, required this.hasLiked});

  final int count;
  final bool hasLiked;
}

/// Data Food Hack yang ditampilkan di feed.
class FoodHack extends CommunityPost {
  const FoodHack({
    required super.id,
    required super.title,
    required super.content,
    required super.author,
    required super.createdAt,
    required this.upvoteCount,
    this.authorIsMerchant = false,
    this.hasUpvoted = false,
    this.commentCount,
  });

  factory FoodHack.fromJson(Map<String, dynamic> json) {
    return FoodHack(
      id: json['id'] as int,
      title: json['title'] as String,
      content: json['content'] as String,
      author: json['author'] as String,
      upvoteCount: json['upvote_count'] as int,
      authorIsMerchant: json['author_is_merchant'] as bool? ?? false,
      hasUpvoted: json['has_upvoted'] as bool? ?? false,
      // Kalau jumlah komentar nggak dikirim, kartu menyembunyikan tombol komentar.
      commentCount: json['comment_count'] as int?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final int upvoteCount;
  final bool authorIsMerchant;
  final bool hasUpvoted;
  final int? commentCount;
}

/// Detail Food Hack juga menyimpan izin edit dan suka untuk akun yang sedang aktif.
class FoodHackDetail {
  const FoodHackDetail({
    required this.post,
    required this.authorId,
    required this.commentCount,
    required this.canEdit,
    required this.canUpvote,
  });

  factory FoodHackDetail.fromJson(Map<String, dynamic> json) {
    return FoodHackDetail(
      // Gunakan lagi data yang dibaca oleh kartu feed, lalu tambahkan izin khusus detail.
      post: FoodHack.fromJson(json),
      authorId: json['author_id'] as int,
      commentCount: json['comment_count'] as int,
      canEdit: json['can_edit'] as bool,
      canUpvote: json['can_upvote'] as bool? ?? false,
    );
  }

  final FoodHack post;
  final int authorId;
  final int commentCount;
  final bool canEdit;
  final bool canUpvote;
}

/// Django sudah mengecek bahwa pesanan ini selesai dan milik penulis ulasan.
class VerifiedReview extends CommunityPost {
  const VerifiedReview({
    required super.id,
    required super.title,
    required super.content,
    required super.author,
    required super.createdAt,
    required this.merchantName,
    required this.rating,
  });

  factory VerifiedReview.fromJson(Map<String, dynamic> json) {
    return VerifiedReview(
      id: json['id'] as int,
      title: json['title'] as String,
      content: json['content'] as String,
      author: json['author'] as String,
      merchantName: json['merchant_name'] as String,
      rating: json['rating'] as int?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String merchantName;

  /// Kalau rating null, kartu tetap tampil tanpa bintang.
  final int? rating;
}

class VerifiedReviewDetail {
  const VerifiedReviewDetail({
    required this.post,
    required this.merchantReply,
    this.merchantReplyUpdatedAt,
    this.merchantReplyAuthor,
    this.foodName,
    this.pickupDate,
    this.canReply = false,
  });

  factory VerifiedReviewDetail.fromJson(Map<String, dynamic> json) {
    // Kalau merchant belum membalas, merchant_reply masih null.
    final reply = json['merchant_reply'] as Map<String, dynamic>?;
    return VerifiedReviewDetail(
      post: VerifiedReview.fromJson(json),
      merchantReply: reply?['content'] as String?,
      merchantReplyAuthor: reply?['author'] as String?,
      foodName: json['food_name'] as String?,
      pickupDate: DateTime.tryParse(json['pickup_date'] as String? ?? ''),
      merchantReplyUpdatedAt:
          DateTime.tryParse(reply?['updated_at'] as String? ?? ''),
      canReply: json['can_reply'] as bool? ?? false,
    );
  }

  final VerifiedReview post;
  final String? merchantReply;
  final DateTime? merchantReplyUpdatedAt;
  final String? merchantReplyAuthor;
  final String? foodName;
  final DateTime? pickupDate;
  final bool canReply;
}

// Tampilkan hanya pesanan yang masih bisa diulas.
class ReviewableOrder {
  const ReviewableOrder({
    required this.id,
    required this.foodName,
    required this.merchantName,
    required this.pickupDate,
    required this.totalPrice,
  });

  factory ReviewableOrder.fromJson(Map<String, dynamic> json) {
    return ReviewableOrder(
      // Baca ID pesanan sebagai teks karena formatnya UUID.
      id: json['id'] as String,
      foodName: json['food_name'] as String,
      merchantName: json['merchant_name'] as String,
      pickupDate: DateTime.parse(json['pickup_date'] as String),
      totalPrice: json['total_price'] as String,
    );
  }

  final String id;
  final String foodName;
  final String merchantName;
  final DateTime pickupDate;
  final String totalPrice;
}
