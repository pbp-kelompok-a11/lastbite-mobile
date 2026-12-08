/// Isian form Buat / Edit Surprise Bag (khusus Merchant).
///
/// Field yang null tidak dikirim. Saat edit, server hanya menerima
/// discounted_price, stock, pickup_start, pickup_end, is_active, dan photo;
/// field lain diabaikan (sama dengan form edit di website).
class BagFormData {
  const BagFormData({
    this.name,
    this.description,
    this.category,
    this.originalPrice,
    this.discountedPrice,
    this.stock,
    this.pickupStart,
    this.pickupEnd,
    this.isActive,
    this.photoDataUrl,
  });

  final String? name;
  final String? description;
  final String? category;
  final int? originalPrice;
  final int? discountedPrice;
  final int? stock;

  /// Format "HH:MM", misalnya "18:00".
  final String? pickupStart;
  final String? pickupEnd;
  final bool? isActive;

  /// Foto sebagai data URL base64 ("data:image/jpeg;base64,...").
  final String? photoDataUrl;

  Map<String, Object> toJson() {
    return {
      if (name != null) 'name': name!.trim(),
      if (description != null) 'description': description!.trim(),
      if (category != null) 'category': category!,
      if (originalPrice != null) 'original_price': originalPrice!,
      if (discountedPrice != null) 'discounted_price': discountedPrice!,
      if (stock != null) 'stock': stock!,
      if (pickupStart != null) 'pickup_start': pickupStart!,
      if (pickupEnd != null) 'pickup_end': pickupEnd!,
      if (isActive != null) 'is_active': isActive!,
      if (photoDataUrl != null) 'photo': photoDataUrl!,
    };
  }
}

/// Persentase diskon, dibulatkan seperti `discount_percent` di Django.
int discountPercent(int originalPrice, int discountedPrice) {
  if (originalPrice <= 0) return 0;
  return ((1 - discountedPrice / originalPrice) * 100).round();
}

/// Validasi sisi klien yang sama dengan DiscountRangeMixin di Django.
/// Mengembalikan pesan error, atau null bila valid.
String? validateDiscount(
  int? originalPrice,
  int? discountedPrice, {
  int min = 30,
  int max = 50,
}) {
  if (originalPrice == null || discountedPrice == null) return null;
  if (discountedPrice >= originalPrice) {
    return 'Harga diskon harus lebih murah dari harga normal.';
  }
  final percent = (1 - discountedPrice / originalPrice) * 100;
  if (percent < min || percent > max) {
    return 'Diskon harus di antara $min–$max% (sekarang ${percent.round()}%).';
  }
  return null;
}

/// Jam selesai pickup harus setelah jam mulai ("HH:MM").
String? validatePickupRange(String? start, String? end) {
  if (start == null || end == null) return null;
  return end.compareTo(start) > 0
      ? null
      : 'Jam selesai pickup harus setelah jam mulai.';
}