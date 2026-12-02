/// Data Food Hack dari API, termasuk jumlah upvote yang dihitung Django.
class FoodHack {
  const FoodHack({
    required this.id,
    required this.title,
    required this.content,
    required this.author,
    required this.upvoteCount,
    required this.createdAt,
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

  final int id;
  final String title;
  final String content;
  final String author;
  final int upvoteCount;
  final DateTime createdAt;
}

/// Ulasan yang oleh Django sudah dicocokkan dengan pesanan selesai milik penulis.
class VerifiedReview {
  const VerifiedReview({
    required this.id,
    required this.title,
    required this.content,
    required this.author,
    required this.merchantName,
    required this.rating,
    required this.createdAt,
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

  final int id;
  final String title;
  final String content;
  final String author;
  final String merchantName;

  /// API dapat mengirim null jika ulasan tersimpan tanpa rating.
  final int? rating;
  final DateTime createdAt;
}
