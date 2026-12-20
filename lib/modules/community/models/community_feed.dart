import 'community_models.dart';

// Kita kirim value ke Django dan tampilkan label di tab.
enum CommunityFeedType {
  all('all', 'Semua'),
  foodHack('food_hack', 'Food Hack'),
  review('review', 'Ulasan');

  const CommunityFeedType(this.value, this.label);

  final String value;
  final String label;

  // Urutan berdasarkan suka cuma ada di Food Hack.
  // Rating khusus ulasan.
  List<CommunityFeedSort> get sortOptions => [
        CommunityFeedSort.newest,
        CommunityFeedSort.oldest,
        if (this == foodHack) CommunityFeedSort.likes,
        if (this == review) ...[
          CommunityFeedSort.ratingHighest,
          CommunityFeedSort.ratingLowest,
        ],
      ];
}

enum CommunityFeedSort {
  newest('newest', 'Terbaru'),
  oldest('oldest', 'Terlama'),
  likes('likes', 'Suka terbanyak'),
  ratingHighest('rating_highest', 'Rating tertinggi'),
  ratingLowest('rating_lowest', 'Rating terendah');

  const CommunityFeedSort(this.value, this.label);

  final String value;
  final String label;
}

class CommunityFeedFilters {
  const CommunityFeedFilters({
    this.type = CommunityFeedType.all,
    this.sort = CommunityFeedSort.newest,
    this.personalOnly = false,
    this.rating = 0,
  });

  final CommunityFeedType type;
  final CommunityFeedSort sort;

  /// Di tab Semua artinya Milikku, di Food Hack artinya Disukai.
  final bool personalOnly;

  /// Kalau nilainya 0, semua rating ikut tampil.
  final int rating;

  // Kalau cuma ganti urutan, pilihan lain tetap kita pakai.
  // Kalau pindah tab, kita bikin filter baru di CommunityFeedControls.
  CommunityFeedFilters copyWith({
    CommunityFeedSort? sort,
    bool? personalOnly,
    int? rating,
  }) {
    return CommunityFeedFilters(
      type: type,
      sort: sort ?? this.sort,
      personalOnly: personalOnly ?? this.personalOnly,
      rating: rating ?? this.rating,
    );
  }
}

class CommunityFeedPage {
  const CommunityFeedPage({
    required this.posts,
    required this.page,
    required this.totalPages,
  });

  // Django sudah membagi hasilnya per halaman.
  // Nilai page dan total_pages menentukan tombol halaman mana yang aktif.
  factory CommunityFeedPage.fromJson(Map<String, dynamic> json) {
    final results = json['results'] as List<dynamic>;
    return CommunityFeedPage(
      posts: results
          .cast<Map<String, dynamic>>()
          .map(CommunityPost.fromJson)
          .toList(),
      page: json['page'] as int,
      totalPages: json['total_pages'] as int,
    );
  }

  final List<CommunityPost> posts;
  final int page;
  final int totalPages;
}
