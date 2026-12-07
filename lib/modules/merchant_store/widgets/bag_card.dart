import 'package:flutter/material.dart';

import '../models/merchant_store.dart';
import 'merchant_styles.dart';
import 'store_photo.dart';

/// Kartu paket Surprise Bag di detail toko dan wishlist (hanya tampilan).
class BagCard extends StatelessWidget {
  const BagCard({super.key, required this.bag});

  final StoreBag bag;

  @override
  Widget build(BuildContext context) {
    final hasDiscount = bag.discountPercent > 0 &&
        bag.originalPrice > bag.discountedPrice;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: MerchantStyles.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              StorePhoto(
                url: bag.imageUrl,
                width: double.infinity,
                height: 140,
                icon: Icons.shopping_bag_outlined,
              ),
              if (hasDiscount)
                Positioned(
                  top: 8,
                  left: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: MerchantStyles.lime,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Text(
                        '-${bag.discountPercent}%',
                        style: MerchantStyles.body.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            bag.name,
            style: MerchantStyles.body.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (bag.storeName.isNotEmpty)
            Text(
              bag.storeName,
              style: MerchantStyles.body.copyWith(
                color: MerchantStyles.muted,
                fontSize: 12,
              ),
            ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(
                MerchantFormat.rupiah(bag.discountedPrice),
                style: MerchantStyles.body.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (hasDiscount)
                Text(
                  MerchantFormat.rupiah(bag.originalPrice),
                  style: MerchantStyles.body.copyWith(
                    color: MerchantStyles.muted,
                    fontSize: 12,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Sisa ${bag.stock} · '
            '${MerchantFormat.time(bag.pickupStart)}–${MerchantFormat.time(bag.pickupEnd)}',
            style: MerchantStyles.body.copyWith(
              color: MerchantStyles.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
