import 'merchant_store.dart';

class StoreFormData {
  const StoreFormData({
    required this.name,
    required this.description,
    required this.address,
    required this.phone,
    required this.businessEmail,
    required this.openingTime,
    required this.closingTime,
  });

  final String name;
  final String description;
  final String address;
  final String phone;
  final String businessEmail;

  /// Format "HH:MM", contoh "10:00".
  final String openingTime;
  final String closingTime;

  Map<String, String> toJson() => {
        'name': name,
        'description': description,
        'address': address,
        'phone': phone,
        'business_email': businessEmail,
        'opening_time': openingTime,
        'closing_time': closingTime,
      };
}

/// Hasil simpan toko: data toko terbaru, pesan sukses,
/// dan peringatan jika alamat belum ditemukan di peta.
class StoreSaveResult {
  const StoreSaveResult({
    required this.store,
    required this.message,
    this.warning,
  });

  final MerchantStore store;
  final String message;
  final String? warning;
}