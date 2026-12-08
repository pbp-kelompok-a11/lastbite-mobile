/// Satu paket Surprise Bag dari API Django (`/api/surprise-bags/...`).
///
/// Nama field JSON sama dengan `StoreBag` di modul Merchant Store, jadi
/// format paket konsisten di seluruh aplikasi.
class SurpriseBag {
  const SurpriseBag({
    required this.id,
    required this.name,
    this.description = '',
    this.category = '',
    this.categoryLabel = '',
    this.originalPrice = 0,
    this.discountedPrice = 0,
    this.discountPercent = 0,
    this.stock = 0,
    this.pickupStart = '',
    this.pickupEnd = '',
    this.imageUrl,
    this.storeName = '',
    this.storeId,
    this.isActive = true,
    this.isAvailable = false,
    this.isWishlisted = false,
    this.distanceKm,
    this.isOwner = false,
    this.canWishlist = false,
    this.canOrder = false,
  });

  factory SurpriseBag.fromJson(Map<String, dynamic> json) {
    return SurpriseBag(
      id: '${json['id']}',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? '',
      categoryLabel: json['category_label'] as String? ?? '',
      originalPrice: (json['original_price'] as num?)?.toDouble() ?? 0,
      discountedPrice: (json['discounted_price'] as num?)?.toDouble() ?? 0,
      discountPercent: (json['discount_percent'] as num?)?.toInt() ?? 0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      pickupStart: json['pickup_start'] as String? ?? '',
      pickupEnd: json['pickup_end'] as String? ?? '',
      imageUrl: _nonEmpty(json['image_url']),
      storeName: json['store_name'] as String? ?? '',
      storeId: (json['store_id'] as num?)?.toInt(),
      isActive: json['is_active'] as bool? ?? true,
      isAvailable: json['is_available'] as bool? ?? false,
      isWishlisted: json['is_wishlisted'] as bool? ?? false,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      isOwner: json['is_owner'] as bool? ?? false,
      canWishlist: json['can_wishlist'] as bool? ?? false,
      canOrder: json['can_order'] as bool? ?? false,
    );
  }

  /// UUID paket.
  final String id;
  final String name;
  final String description;

  /// Kode kategori, misalnya `bakery`; [categoryLabel] untuk ditampilkan.
  final String category;
  final String categoryLabel;
  final double originalPrice;
  final double discountedPrice;
  final int discountPercent;
  final int stock;

  /// Format "HH:MM" dari Django, misalnya "18:00".
  final String pickupStart;
  final String pickupEnd;
  final String? imageUrl;
  final String storeName;
  final int? storeId;
  final bool isActive;

  /// Aktif dan stoknya masih ada (dihitung server).
  final bool isAvailable;
  final bool isWishlisted;
  final double? distanceKm;

  // ---- Hanya terisi di endpoint detail ----
  final bool isOwner;
  final bool canWishlist;
  final bool canOrder;

  bool get isSoldOut => stock <= 0;

  /// "18.00–20.00", format jam yang dipakai desain Figma.
  String get pickupLabel {
    if (pickupStart.isEmpty || pickupEnd.isEmpty) return '';
    return '${_dotTime(pickupStart)}–${_dotTime(pickupEnd)}';
  }

  SurpriseBag copyWith({bool? isWishlisted, int? stock, bool? isActive}) {
    final newStock = stock ?? this.stock;
    final newActive = isActive ?? this.isActive;
    return SurpriseBag(
      id: id,
      name: name,
      description: description,
      category: category,
      categoryLabel: categoryLabel,
      originalPrice: originalPrice,
      discountedPrice: discountedPrice,
      discountPercent: discountPercent,
      stock: newStock,
      pickupStart: pickupStart,
      pickupEnd: pickupEnd,
      imageUrl: imageUrl,
      storeName: storeName,
      storeId: storeId,
      isActive: newActive,
      isAvailable: newActive && newStock > 0,
      isWishlisted: isWishlisted ?? this.isWishlisted,
      distanceKm: distanceKm,
      isOwner: isOwner,
      canWishlist: canWishlist,
      canOrder: canOrder && newActive && newStock > 0,
    );
  }

  static String _dotTime(String value) => value.replaceAll(':', '.');

  static String? _nonEmpty(Object? value) =>
      value is String && value.isNotEmpty ? value : null;
}

/// Satu halaman katalog dari `GET /api/surprise-bags/catalog/`.
class SurpriseBagPage {
  const SurpriseBagPage({
    required this.results,
    this.count = 0,
    this.page = 1,
    this.pageSize = 12,
    this.totalPages = 1,
  });

  factory SurpriseBagPage.fromJson(Map<String, dynamic> json) {
    final results = json['results'];
    return SurpriseBagPage(
      results: results is List
          ? results
              .whereType<Map<String, dynamic>>()
              .map(SurpriseBag.fromJson)
              .toList()
          : const [],
      count: (json['count'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['page_size'] as num?)?.toInt() ?? 12,
      totalPages: (json['total_pages'] as num?)?.toInt() ?? 1,
    );
  }

  final List<SurpriseBag> results;
  final int count;
  final int page;
  final int pageSize;
  final int totalPages;

  bool get hasNext => page < totalPages;
  bool get hasPrevious => page > 1;
}

/// "Rp20.000" — format harga yang dipakai desain Figma.
String formatRupiah(num value) {
  final digits = value.round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}Rp$buffer';
}