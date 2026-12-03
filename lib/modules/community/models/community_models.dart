/// Data yang dimiliki kedua jenis posting dalam feed gabungan.
sealed class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.title,
    required this.content,
    required this.author,
    required this.createdAt,
  });

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    return switch (json['post_type']) {
      'food_hack' => FoodHack.fromJson(json),
      'review' => VerifiedReview.fromJson(json),
      _ => throw const FormatException('Jenis posting Community tidak valid.'),
    };
  }

  final int id;
  final String title;
  final String content;
  final String author;
  final DateTime createdAt;
}

/// Data Food Hack dari API, termasuk jumlah upvote yang dihitung Django.
class FoodHack extends CommunityPost {
  const FoodHack({
    required super.id,
    required super.title,
    required super.content,
    required super.author,
    required super.createdAt,
    required this.upvoteCount,
  });

  factory FoodHack.fromJson(Map<String, dynamic> json) {
    return FoodHack(
      id: json['id'] as int,
      title: json['title'] as String,
      content: json['content'] as String,
      author: json['author'] as String,
      upvoteCount: json['upvote_count'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final int upvoteCount;
}

/// Ulasan yang oleh Django sudah dicocokkan dengan pesanan selesai milik penulis.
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

  /// API dapat mengirim null jika ulasan tersimpan tanpa rating.
  final int? rating;
}
