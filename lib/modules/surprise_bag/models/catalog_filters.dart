/// Pilihan kategori / urutan dari `GET /api/surprise-bags/options/`.
class BagChoice {
  const BagChoice({required this.value, required this.label, this.emoji = ''});

  factory BagChoice.fromJson(Map<String, dynamic> json) {
    return BagChoice(
      value: json['value'] as String? ?? '',
      label: json['label'] as String? ?? '',
      emoji: json['emoji'] as String? ?? '',
    );
  }

  final String value;
  final String label;
  final String emoji;
}

/// Opsi katalog. [fallback] dipakai bila endpoint options gagal dimuat,
/// isinya mengikuti CATEGORY_CHOICES & CATALOG_SORT_CHOICES di Django.
class BagOptions {
  const BagOptions({
    required this.categories,
    required this.sortOptions,
    this.minDiscount = 30,
    this.maxDiscount = 50,
  });

  factory BagOptions.fromJson(Map<String, dynamic> json) {
    List<BagChoice> choices(Object? raw) => raw is List
        ? raw.whereType<Map<String, dynamic>>().map(BagChoice.fromJson).toList()
        : const [];
    final range = json['discount_range'];
    return BagOptions(
      categories: choices(json['categories']),
      sortOptions: choices(json['sort_options']),
      minDiscount: range is Map ? (range['min'] as num?)?.toInt() ?? 30 : 30,
      maxDiscount: range is Map ? (range['max'] as num?)?.toInt() ?? 50 : 50,
    );
  }

  static const fallback = BagOptions(
    categories: [
      BagChoice(value: 'bakery', label: 'Bakery & Pastry', emoji: '🥐'),
      BagChoice(value: 'meal', label: 'Nasi & Lauk', emoji: '🍱'),
      BagChoice(value: 'snack', label: 'Snack & Jajanan', emoji: '🥪'),
      BagChoice(value: 'dessert', label: 'Dessert & Kue', emoji: '🍰'),
      BagChoice(value: 'beverage', label: 'Minuman', emoji: '🧋'),
      BagChoice(value: 'mixed', label: 'Campuran', emoji: '🛍️'),
    ],
    sortOptions: [
      BagChoice(value: 'newest', label: 'Terbaru'),
      BagChoice(value: 'price_asc', label: 'Harga termurah'),
      BagChoice(value: 'price_desc', label: 'Harga termahal'),
      BagChoice(value: 'discount', label: 'Diskon terbesar'),
      BagChoice(value: 'nearest', label: 'Terdekat'),
    ],
  );

  final List<BagChoice> categories;
  final List<BagChoice> sortOptions;
  final int minDiscount;
  final int maxDiscount;

  String categoryLabel(String value) {
    for (final choice in categories) {
      if (choice.value == value) return choice.label;
    }
    return 'Semua';
  }

  String sortLabel(String value) {
    for (final choice in sortOptions) {
      if (choice.value == value) return choice.label;
    }
    return 'Terbaru';
  }
}

/// Filter katalog yang dikirim sebagai query string ke Django.
/// Nilai default tidak ikut dikirim, sama seperti katalog di website.
class CatalogFilters {
  const CatalogFilters({
    this.query = '',
    this.category = '',
    this.minPrice,
    this.maxPrice,
    this.includeSoldOut = false,
    this.sort = 'newest',
  });

  final String query;

  /// Kosong berarti semua kategori.
  final String category;
  final int? minPrice;
  final int? maxPrice;

  /// false = hanya yang stoknya masih ada (default server).
  final bool includeSoldOut;
  final String sort;

  /// Jumlah filter di bottom sheet yang aktif, untuk label chip "Filter (2)".
  int get activeSheetFilters =>
      (minPrice != null ? 1 : 0) +
      (maxPrice != null ? 1 : 0) +
      (includeSoldOut ? 1 : 0);

  Map<String, String> toQuery() {
    final trimmed = query.trim();
    return {
      if (trimmed.isNotEmpty) 'q': trimmed,
      if (category.isNotEmpty) 'category': category,
      if (minPrice != null) 'min_price': '$minPrice',
      if (maxPrice != null) 'max_price': '$maxPrice',
      if (includeSoldOut) 'stock': 'all',
      if (sort != 'newest') 'sort': sort,
    };
  }

  /// [clearMinPrice]/[clearMaxPrice] diperlukan karena `null` pada parameter
  /// biasa berarti "tidak diubah".
  CatalogFilters copyWith({
    String? query,
    String? category,
    int? minPrice,
    int? maxPrice,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
    bool? includeSoldOut,
    String? sort,
  }) {
    return CatalogFilters(
      query: query ?? this.query,
      category: category ?? this.category,
      minPrice: clearMinPrice ? null : minPrice ?? this.minPrice,
      maxPrice: clearMaxPrice ? null : maxPrice ?? this.maxPrice,
      includeSoldOut: includeSoldOut ?? this.includeSoldOut,
      sort: sort ?? this.sort,
    );
  }
}