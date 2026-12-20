/// Form buat dan edit Food Hack mengirim dua kolom yang sama.
class FoodHackFormData {
  const FoodHackFormData({required this.title, required this.content});

  final String title;
  final String content;

  // Nama kolom ini sama dengan fields di FoodHackForm milik Django.
  Map<String, String> toJson() {
    return {'title': title, 'content': content};
  }
}

/// Django menentukan penulis dari sesi login dan judul dari pesanan yang dipilih.
class ReviewFormData {
  const ReviewFormData({
    required this.orderId,
    required this.rating,
    required this.content,
  });

  final String orderId;
  final int rating;
  final String content;

  // Ubah nama orderId di Dart menjadi related_order sesuai kolom yang dibaca Django.
  // Tipe Object dipakai karena ID pesanan berupa teks dan rating berupa angka.
  Map<String, Object> toJson() {
    return {
      'related_order': orderId,
      'rating': rating,
      'content': content,
    };
  }
}
