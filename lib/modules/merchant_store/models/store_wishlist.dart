import 'merchant_store.dart';

/// Isi Wishlist customer dari GET /api/merchant-stores/wishlist/:
/// toko yang disimpan dan paket Surprise Bag yang disimpan.
class StoreWishlist {
  const StoreWishlist({this.stores = const [], this.bags = const []});

  factory StoreWishlist.fromJson(Map<String, dynamic> json) {
    final stores = json['stores'];
    final bags = json['bags'];
    return StoreWishlist(
      stores: stores is List
          ? stores
              .whereType<Map<String, dynamic>>()
              .map(MerchantStore.fromJson)
              .toList()
          : const [],
      bags: bags is List
          ? bags
              .whereType<Map<String, dynamic>>()
              .map(StoreBag.fromJson)
              .toList()
          : const [],
    );
  }

  final List<MerchantStore> stores;
  final List<StoreBag> bags;
}