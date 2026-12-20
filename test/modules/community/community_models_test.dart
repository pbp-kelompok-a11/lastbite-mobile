import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/community/models/community_form_data.dart';
import 'package:lastbite_mobile/modules/community/models/community_models.dart';
import 'package:lastbite_mobile/modules/community/models/food_hack_comment.dart';

FoodHackComment _comment(int id, {int? parentId}) {
  return FoodHackComment(
    id: id,
    author: 'Nadia',
    content: 'Komentar $id',
    createdAt: DateTime.utc(2026),
    parentId: parentId,
    parentAuthor: parentId == null ? null : 'Bima',
    canEdit: false,
  );
}

void main() {
  test('Form Food Hack hanya mengirim judul dan isi', () {
    const data = FoodHackFormData(title: 'Roti', content: 'Bekukan roti.');
    expect(data.toJson(), {'title': 'Roti', 'content': 'Bekukan roti.'});
  });

  test('Form ulasan mengirim ID pesanan berupa teks dan rating berupa angka',
      () {
    const data = ReviewFormData(orderId: '001', rating: 5, content: 'Enak.');
    expect(data.toJson(), {
      'related_order': '001',
      'rating': 5,
      'content': 'Enak.',
    });
  });

  test('Jenis postingan yang tidak dikenali ditolak saat parsing', () {
    expect(
      () => CommunityPost.fromJson({'post_type': 'other'}),
      throwsFormatException,
    );
  });

  test('Balasan mengikuti induknya dan komentar tanpa induk tetap tampil', () {
    final data = FoodHackCommentList(
      canComment: true,
      comments: [
        _comment(1),
        _comment(2, parentId: 99),
        _comment(3, parentId: 1),
        _comment(4, parentId: 1),
        _comment(5, parentId: 3),
      ],
    );
    final entries = data.threadedComments;
    expect(entries.map((entry) => entry.comment.id), [1, 3, 5, 4, 2]);
    expect(entries.map((entry) => entry.depth), [0, 1, 2, 1, 0]);
  });

  test('Komentar yang saling menunjuk tetap tampil satu kali', () {
    final data = FoodHackCommentList(
      canComment: false,
      comments: [_comment(1, parentId: 2), _comment(2, parentId: 1)],
    );
    final entries = data.threadedComments;
    expect(entries.map((entry) => entry.comment.id), [1, 2]);
    expect(entries.map((entry) => entry.depth), [0, 0]);
  });
}
