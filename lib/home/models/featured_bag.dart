import '../../core/api_config.dart';

/// Paket Surprise Bag untuk bagian "Paket pilihan hari ini" di Beranda.
/// Data dari GET /api/surprise-bags/ (hanya paket aktif dan masih ada stok).
class FeaturedBag {
  const FeaturedBag({
    required this.id,
    required this.name,
    required this.merchantName,
    required this.imageSrc,
    required this.stock,
    required this.originalPrice,
    required this.discountedPrice,
    required this.pickupStart,
    required this.pickupEnd,
  });

  factory FeaturedBag.fromJson(Map<String, dynamic> json) {
    return FeaturedBag(
      id: '${json['id']}',
      name: json['name'] as String? ?? '',
      merchantName: json['merchant_name'] as String? ?? '',
      imageSrc: json['image_src'] as String? ?? '',
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      originalPrice: _price(json['original_price']),
      discountedPrice: _price(json['discounted_price']),
      pickupStart: _hourMinute(json['pickup_start']),
      pickupEnd: _hourMinute(json['pickup_end']),
    );
  }

  final String id;
  final String name;
  final String merchantName;

  /// Bisa berupa URL lengkap atau path relatif seperti "/media/...".
  final String imageSrc;
  final int stock;
  final double originalPrice;
  final double discountedPrice;

  /// Format "HH:MM".
  final String pickupStart;
  final String pickupEnd;

  /// 40000 -> 20000 berarti 50.
  int get discountPercent {
    if (originalPrice <= 0) return 0;
    return ((1 - discountedPrice / originalPrice) * 100).round();
  }

  /// URL gambar siap pakai, atau null jika paket tidak punya gambar.
  String? get imageUrl {
    if (imageSrc.isEmpty) return null;
    final uri = Uri.tryParse(imageSrc);
    if (uri != null && uri.hasScheme) return imageSrc;
    return ApiConfig.url(imageSrc);
  }

  /// DecimalField Django dikirim sebagai teks, contoh "40000.00".
  static double _price(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  /// "18:00:00" -> "18:00".
  static String _hourMinute(Object? value) {
    final text = value is String ? value : '';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }
}