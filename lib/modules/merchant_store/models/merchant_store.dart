class MerchantStore {
  const MerchantStore({
    required this.id,
    required this.name,
    this.description = '',
    this.address = '',
    this.phone = '',
    this.businessEmail = '',
    this.openingTime = '',
    this.closingTime = '',
    this.hours = '',
    this.isOpen = false,
    this.isActive = true,
    this.photoUrl,
    this.latitude,
    this.longitude,
    this.distanceKm,
    this.rating,
    this.ratingCount = 0,
    this.bagCount = 0,
    this.wishlisted = false,
    this.isOwner = false,
    this.canWishlist = false,
    this.canRate = false,
    this.userRating = 0,
    this.bags = const [],
  });

  factory MerchantStore.fromJson(Map<String, dynamic> json) {
    final bags = json['bags'];
    return MerchantStore(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      address: json['address'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      businessEmail: json['business_email'] as String? ?? '',
      openingTime: json['opening_time'] as String? ?? '',
      closingTime: json['closing_time'] as String? ?? '',
      hours: json['hours'] as String? ?? '',
      isOpen: json['is_open'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      photoUrl: json['photo'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toDouble(),
      ratingCount: json['rating_count'] as int? ?? 0,
      bagCount: json['bag_count'] as int? ?? 0,
      wishlisted: json['wishlisted'] as bool? ?? false,
      isOwner: json['is_owner'] as bool? ?? false,
      canWishlist: json['can_wishlist'] as bool? ?? false,
      canRate: json['can_rate'] as bool? ?? false,
      userRating: json['user_rating'] as int? ?? 0,
      bags: bags is List
          ? bags
              .whereType<Map<String, dynamic>>()
              .map(StoreBag.fromJson)
              .toList()
          : const [],
    );
  }

  final int id;
  final String name;
  final String description;
  final String address;
  final String phone;
  final String businessEmail;

  /// Format "HH:MM" dari Django, misal "10:00".
  final String openingTime;
  final String closingTime;

  /// Format "10:00 - 20:00".
  final String hours;
  final bool isOpen;
  final bool isActive;
  final String? photoUrl;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;

  /// Rata-rata rating; null jika belum ada rating.
  final double? rating;
  final int ratingCount;

  /// Jumlah Surprise Bag aktif yang masih ada stoknya.
  final int bagCount;
  final bool wishlisted;

  // ---- Khusus halaman detail ----
  final bool isOwner;
  final bool canWishlist;
  final bool canRate;
  final int userRating;
  final List<StoreBag> bags;

  bool get hasCoordinates => latitude != null && longitude != null;

  MerchantStore copyWith({
    bool? wishlisted,
    double? rating,
    int? ratingCount,
    int? userRating,
  }) {
    return MerchantStore(
      id: id,
      name: name,
      description: description,
      address: address,
      phone: phone,
      businessEmail: businessEmail,
      openingTime: openingTime,
      closingTime: closingTime,
      hours: hours,
      isOpen: isOpen,
      isActive: isActive,
      photoUrl: photoUrl,
      latitude: latitude,
      longitude: longitude,
      distanceKm: distanceKm,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      bagCount: bagCount,
      wishlisted: wishlisted ?? this.wishlisted,
      isOwner: isOwner,
      canWishlist: canWishlist,
      canRate: canRate,
      userRating: userRating ?? this.userRating,
      bags: bags,
    );
  }
}

/// Paket Surprise Bag milik sebuah toko.
/// Datanya milik modul Surprise Bag; modul Merchant Store hanya membacanya.
class StoreBag {
  const StoreBag({
    required this.id,
    required this.name,
    this.description = '',
    this.originalPrice = 0,
    this.discountedPrice = 0,
    this.discountPercent = 0,
    this.stock = 0,
    this.pickupStart = '',
    this.pickupEnd = '',
    this.imageUrl,
    this.storeName = '',
    this.storeId,
  });

  factory StoreBag.fromJson(Map<String, dynamic> json) {
    return StoreBag(
      id: '${json['id']}',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      originalPrice: (json['original_price'] as num?)?.toDouble() ?? 0,
      discountedPrice: (json['discounted_price'] as num?)?.toDouble() ?? 0,
      discountPercent: json['discount_percent'] as int? ?? 0,
      stock: json['stock'] as int? ?? 0,
      pickupStart: json['pickup_start'] as String? ?? '',
      pickupEnd: json['pickup_end'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      storeName: json['store_name'] as String? ?? '',
      storeId: json['store_id'] as int?,
    );
  }

  final String id;
  final String name;
  final String description;
  final double originalPrice;
  final double discountedPrice;
  final int discountPercent;
  final int stock;
  final String pickupStart;
  final String pickupEnd;
  final String? imageUrl;
  final String storeName;
  final int? storeId;
}