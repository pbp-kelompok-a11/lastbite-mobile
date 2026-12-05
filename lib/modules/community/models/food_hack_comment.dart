/// Komentar yang sudah disimpan Django, termasuk relasi balasan dari web.
class FoodHackComment {
  const FoodHackComment({
    required this.id,
    required this.author,
    required this.content,
    required this.createdAt,
    required this.parentId,
    required this.parentAuthor,
    required this.canEdit,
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
    );
  }

  final int id;
  final String author;
  final String content;
  final DateTime createdAt;
  final int? parentId;
  final String? parentAuthor;
  final bool canEdit;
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
}
