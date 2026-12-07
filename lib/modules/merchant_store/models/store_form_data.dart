import 'merchant_store.dart';

/// Isian form Buat/Edit toko yang dikirim ke
/// POST /api/merchant-stores/my/ dan POST /api/merchant-stores/my/edit/.
class StoreFormData {
  const StoreFormData({
    required this.name,
    required this.description,
    required this.address,
    required this.phone,
    required this.businessEmail,
    required this.openingTime,
    required this.closingTime,
    this.photo,
  });

  final String name;
  final String description;
  final String address;
  final String phone;
  final String businessEmail;

  /// Format "HH:MM", contoh "10:00".
  final String openingTime;
  final String closingTime;

  /// Foto baru sebagai data URL base64 ("data:image/jpeg;base64,...").
  /// null berarti foto tidak diubah.
  final String? photo;

  Map<String, String> toJson() {
    final newPhoto = photo;
    return {
      'name': name,
      'description': description,
      'address': address,
      'phone': phone,
      'business_email': businessEmail,
      'opening_time': openingTime,
      'closing_time': closingTime,
      if (newPhoto != null) 'photo': newPhoto,
    };
  }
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