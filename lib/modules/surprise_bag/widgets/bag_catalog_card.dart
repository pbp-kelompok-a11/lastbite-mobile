import 'package:flutter/material.dart';

import '../models/surprise_bag.dart';
import 'bag_styles.dart';

/// Kartu paket di katalog: foto, chip diskon, tombol hati, nama, toko,
/// harga, sisa stok, dan jam pickup.
class BagCatalogCard extends StatelessWidget {
  const BagCatalogCard({
    super.key,
    required this.bag,
    this.onTap,
    this.onToggleWishlist,
  });

  final SurpriseBag bag;
  final VoidCallback? onTap;

  /// Null berarti tombol hati disembunyikan (Guest dan Merchant).
  final VoidCallback? onToggleWishlist;

  @override
  Widget build(BuildContext context) {
    final hasDiscount =
        bag.discountPercent > 0 && bag.originalPrice > bag.discountedPrice;
    final muted = BagStyles.body.copyWith(color: BagStyles.muted, fontSize: 12);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BagStyles.cardRadius,
          side: BorderSide(color: BagStyles.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    BagPhoto(
                      url: bag.imageUrl,
                      height: bag.imageUrl?.isNotEmpty == true ? 150 : 76,
                    ),
                    if (hasDiscount)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: _DiscountChip(percent: bag.discountPercent),
                      ),
                    if (bag.isSoldOut)
                      const Positioned(
                        bottom: 8,
                        left: 8,
                        child: _SoldOutChip(),
                      ),
                    if (onToggleWishlist != null)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: _WishlistButton(
                          wishlisted: bag.isWishlisted,
                          onPressed: onToggleWishlist!,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  bag.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: BagStyles.body.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (bag.storeName.isNotEmpty)
                  Text(
                    bag.storeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(
                      formatRupiah(bag.discountedPrice),
                      style: BagStyles.body.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (hasDiscount)
                      Text(
                        formatRupiah(bag.originalPrice),
                        style: muted.copyWith(
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    bag.isSoldOut ? 'Habis' : 'Sisa ${bag.stock}',
                    if (bag.pickupLabel.isNotEmpty) bag.pickupLabel,
                  ].join(' · '),
                  style: muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Foto paket. Jika URL kosong atau gagal dimuat, tampil ikon pengganti
/// supaya tata letak tetap rapi.
class BagPhoto extends StatelessWidget {
  const BagPhoto({
    super.key,
    required this.url,
    this.height,
    this.width = double.infinity,
    this.radius = 12,
  });

  final String? url;
  final double? height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: BagStyles.pill,
      alignment: Alignment.center,
      child: const Icon(
        Icons.shopping_bag_outlined,
        color: BagStyles.ink,
        size: 30,
      ),
    );
    final source = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: source == null || source.isEmpty
          ? placeholder
          : Image.network(
              source,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => placeholder,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
            ),
    );
  }
}

class _DiscountChip extends StatelessWidget {
  const _DiscountChip({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BagStyles.lime,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          '−$percent%',
          style: BagStyles.body.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SoldOutChip extends StatelessWidget {
  const _SoldOutChip();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BagStyles.ink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          'Habis',
          style: BagStyles.body.copyWith(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _WishlistButton extends StatelessWidget {
  const _WishlistButton({required this.wishlisted, required this.onPressed});

  final bool wishlisted;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: wishlisted ? 'Hapus dari wishlist' : 'Simpan ke wishlist',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: wishlisted ? BagStyles.danger : BagStyles.ink,
      ),
      icon: Icon(wishlisted ? Icons.favorite : Icons.favorite_border, size: 20),
    );
  }
}
