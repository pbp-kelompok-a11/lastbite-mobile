/// Komentar yang sudah disimpan Django beserta relasi ke komentar induknya.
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

  /// Tampilkan balasan setelah induknya sambil menjaga urutan antarsaudara.
  Iterable<({FoodHackComment comment, int depth})> get threadedComments sync* {
    final ids = comments.map((comment) => comment.id).toSet();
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

    final pending = [
      for (final root in roots.reversed) (comment: root, depth: 0),
    ];
    final displayed = <int>{};
    while (pending.isNotEmpty) {
      final entry = pending.removeLast();
      displayed.add(entry.comment.id);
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

    // Data lama dengan relasi melingkar tetap bisa dibaca.
    for (final comment in comments) {
      if (!displayed.contains(comment.id)) yield (comment: comment, depth: 0);
    }
  }
}
