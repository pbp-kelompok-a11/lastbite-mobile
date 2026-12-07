/// Merepresentasikan satu catatan penyelamatan makanan (ImpactLog)
/// baik yang tercatat otomatis dari pesanan Order maupun input manual.
class ImpactLog {
  final String id;
  final String foodName;
  final int quantity;
  final double originalPrice;
  final double discountedPrice;
  final String source; // 'order' atau 'manual'
  final String sourceDisplay;
  final String? orderId;
  final String notes;
  final String storeName;
  final double foodWeightKg;
  final double moneySaved;
  final double carbonPreventedKg;
  final String formattedDate;
  final DateTime createdAt;

  const ImpactLog({
    required this.id,
    required this.foodName,
    required this.quantity,
    required this.originalPrice,
    required this.discountedPrice,
    required this.source,
    required this.sourceDisplay,
    this.orderId,
    required this.notes,
    required this.storeName,
    required this.foodWeightKg,
    required this.moneySaved,
    required this.carbonPreventedKg,
    required this.formattedDate,
    required this.createdAt,
  });

  /// Menandai apakah log berasal dari transaksi Order (bersifat imutabel).
  bool get isOrder => source == 'order';

  /// Menandai apakah log dibuat manual oleh customer (boleh diedit/dihapus).
  bool get isManual => source == 'manual';

  /// Estimasi jarak perjalanan mobil yang setara dengan emisi CO2 yang dicegah.
  int get equivalentKm => (carbonPreventedKg * 4.0).round();

  /// Mengambil format tanggal singkat (misal "28 Nov 2026" -> "28 Nov") untuk daftar ringkas.
  String get shortDate {
    final parts = formattedDate.split(' ');
    if (parts.length >= 2) {
      final monthShort = parts[1].length > 3 ? parts[1].substring(0, 3) : parts[1];
      return '${parts[0]} $monthShort';
    }
    return formattedDate;
  }

  /// Konversi aman nilai dinamis (string DecimalField DRF atau num) ke double.
  static double _parseDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  /// Mengonversi payload JSON dari endpoint DRF menjadi objek ImpactLog.
  factory ImpactLog.fromJson(Map<String, dynamic> json) {
    final int qty = (json['quantity'] as num?)?.toInt() ?? 1;
    final double orig = _parseDouble(json['original_price']);
    final double disc = _parseDouble(json['discounted_price']);
    final double carbon = _parseDouble(
      json['carbon_prevented_kg'],
      qty * 0.3 * 2.5,
    );

    return ImpactLog(
      id: (json['id'] ?? '').toString(),
      foodName: (json['food_name'] ?? '').toString(),
      quantity: qty,
      originalPrice: orig,
      discountedPrice: disc,
      source: (json['source'] ?? 'manual').toString(),
      sourceDisplay: (json['source_display'] ?? '').toString(),
      orderId: json['order_id']?.toString(),
      notes: (json['notes'] ?? '').toString(),
      storeName: (json['store_name'] ?? '[Nama Toko]').toString(),
      foodWeightKg: _parseDouble(json['food_weight_kg'], qty * 0.3),
      moneySaved: _parseDouble(json['money_saved'], (orig - disc) * qty),
      carbonPreventedKg: carbon,
      formattedDate: (json['formatted_date'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  /// Mengubah data form ke format Map JSON untuk dikirim saat Create/Edit log.
  static Map<String, dynamic> toFormPayload({
    required String foodName,
    required int quantity,
    required double originalPrice,
    required double discountedPrice,
    String notes = '',
  }) {
    return {
      'food_name': foodName.trim(),
      'quantity': quantity,
      'original_price': originalPrice.toStringAsFixed(0),
      'discounted_price': discountedPrice.toStringAsFixed(0),
      'notes': notes.trim(),
    };
  }
}