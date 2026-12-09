import 'package:flutter/material.dart';

import '../../modules/merchant_store/widgets/merchant_styles.dart';
import '../../modules/merchant_store/widgets/store_photo.dart';
import '../models/featured_bag.dart';

/// Kartu besar "Paket pilihan hari ini": foto, label diskon,
/// nama paket, nama toko, harga, sisa stok, dan jam pickup.
class FeaturedBagCard extends StatelessWidget {
  const FeaturedBagCard({super.key, required this.bag, required this.onTap});

  final FeaturedBag bag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final discount = bag.discountPercent;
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    StorePhoto(
                      url: bag.imageUrl,
                      width: double.infinity,
                      height: bag.imageUrl?.isNotEmpty == true ? 124 : 64,
                      radius: 12,
                      icon: Icons.shopping_bag_outlined,
                    ),
                    if (discount > 0)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: MerchantStyles.lime,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '-$discount%',
                            style: MerchantStyles.body.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  bag.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MerchantStyles.body.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bag.merchantName,
                  style: MerchantStyles.body.copyWith(
                    color: MerchantStyles.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      MerchantFormat.rupiah(bag.discountedPrice),
                      style: MerchantStyles.body.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (bag.originalPrice > bag.discountedPrice)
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
                const SizedBox(height: 2),
                Text(
                  'Sisa ${bag.stock} · '
                  '${MerchantFormat.time(bag.pickupStart)}–'
                  '${MerchantFormat.time(bag.pickupEnd)}',
                  style: MerchantStyles.body.copyWith(
                    color: MerchantStyles.muted,
                    fontSize: 12,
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
