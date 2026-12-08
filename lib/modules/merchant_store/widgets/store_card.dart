import 'package:flutter/material.dart';

import '../models/merchant_store.dart';
import 'merchant_styles.dart';
import 'store_photo.dart';

/// Kartu toko di direktori dan wishlist:
/// foto, nama, "4,8★ · 0,8 km", dan status jam buka.
class StoreCard extends StatelessWidget {
  const StoreCard({
    super.key,
    required this.store,
    required this.onTap,
    this.footer,
  });

  final MerchantStore store;
  final VoidCallback onTap;

  /// Teks baris ketiga. Jika null, tampilkan status jam buka.
  /// Wishlist memakai ini untuk "1 Surprise Bag tersedia".
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: MerchantStyles.cardRadius,
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: MerchantStyles.card,
            child: Row(
              children: [
                StorePhoto(url: store.photoUrl, width: 72, height: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: MerchantStyles.body.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        storeMetaLine(store),
                        style: MerchantStyles.body.copyWith(
                          color: MerchantStyles.muted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        footer ?? storeHoursLine(store),
                        style: MerchantStyles.body.copyWith(
                          color: footer != null || store.isOpen
                              ? MerchantStyles.open
                              : MerchantStyles.closed,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "4,8★ · 0,8 km" atau "Belum ada rating · 0,8 km".
String storeMetaLine(MerchantStore store) {
  final rating = store.rating;
  final distance = store.distanceKm;
  final parts = <String>[
    rating == null ? 'Belum ada rating' : '${MerchantFormat.rating(rating)}★',
    if (distance != null) MerchantFormat.distance(distance),
  ];
  return parts.join(' · ');
}

/// "Buka hingga 20.00" atau "Tutup · buka 10.00".
String storeHoursLine(MerchantStore store) {
  if (store.isOpen) {
    return 'Buka hingga ${MerchantFormat.time(store.closingTime)}';
  }
  return 'Tutup · buka ${MerchantFormat.time(store.openingTime)}';
}