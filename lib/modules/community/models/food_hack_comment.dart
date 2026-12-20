/// Kalau komentar ini balasan, parentId menunjuk ke komentar yang dibalas.
class FoodHackComment {
  const FoodHackComment({
    required this.id,
    required this.author,
    required this.content,
    required this.createdAt,
    required this.parentId,
    required this.parentAuthor,
    required this.canEdit,
    this.authorIsMerchant = false,
    this.isPostAuthor,
    this.likeCount = 0,
    this.hasLiked = false,
  });

  factory FoodHackComment.fromJson(Map<String, dynamic> json) {
    return FoodHackComment(
      id: json['id'] as int,
      author: json['author'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      parentId: json['parent_id'] as int?,
      parentAuthor: json['parent_author'] as String?,
      canEdit: json['can_edit'] as bool,
      authorIsMerchant: json['author_is_merchant'] as bool? ?? false,
      // Kalau field ini nggak ada, kartu komentar membandingkan nama penulis.
      isPostAuthor: json['is_post_author'] as bool?,
      likeCount: json['like_count'] as int? ?? 0,
      hasLiked: json['has_liked'] as bool? ?? false,
    );
  }

  final int id;
  final String author;
  final String content;
  final DateTime createdAt;
  final int? parentId;
  final String? parentAuthor;
  final bool canEdit;
  final bool authorIsMerchant;
  final bool? isPostAuthor;
  final int likeCount;
  final bool hasLiked;
}

class FoodHackCommentList {
  const FoodHackCommentList({required this.comments, required this.canComment});

  factory FoodHackCommentList.fromJson(Map<String, dynamic> json) {
    return FoodHackCommentList(
      comments: (json['results'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(FoodHackComment.fromJson)
          .toList(),
      canComment: json['can_comment'] as bool,
    );
  }

  final List<FoodHackComment> comments;
  final bool canComment;

  /// Susun balasan tepat di bawah komentar yang dibalas.
  Iterable<({FoodHackComment comment, int depth})> get threadedComments sync* {
    final ids = comments.map((comment) => comment.id).toSet();
    // Kalau induknya sudah dihapus, balasannya tetap muncul di tingkat paling atas.
    final roots = <FoodHackComment>[];
    final replies = <int, List<FoodHackComment>>{};
    for (final comment in comments) {
      final parentId = comment.parentId;
      if (parentId == null || !ids.contains(parentId)) {
        roots.add(comment);
      } else {
        (replies[parentId] ??= []).add(comment);
      }
    }

    // Kita ambil item paling akhir dengan removeLast.
    // Balik urutannya dulu supaya komentar pertama dari Django tetap muncul duluan.
    final pending = [
      for (final root in roots.reversed) (comment: root, depth: 0),
    ];
    final displayed = <int>{};
    while (pending.isNotEmpty) {
      final entry = pending.removeLast();
      displayed.add(entry.comment.id);
      // Tampilkan semua balasannya sebelum lanjut ke komentar berikutnya.
      yield entry;
      final children = replies[entry.comment.id];
      if (children != null) {
        pending.addAll(
          children.reversed.map(
            (child) => (comment: child, depth: entry.depth + 1),
          ),
        );
      }
    }

    // Kalau dua komentar saling menunjuk sebagai induk, keduanya bisa terlewat.
    // Tampilkan yang belum muncul di tingkat paling atas.
    for (final comment in comments) {
      if (!displayed.contains(comment.id)) yield (comment: comment, depth: 0);
    }
  }
}
