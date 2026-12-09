import 'package:flutter/material.dart';

import '../../modules/merchant_store/widgets/merchant_styles.dart';

/// Lokasi foto kartu hijau di Beranda (diekspor dari Figma).
const homeHeroImage = 'assets/home/hero.png';

/// Kartu sambutan untuk semua peran di Beranda.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MerchantStyles.ink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: MerchantStyles.heading.copyWith(
              color: MerchantStyles.cream,
              fontSize: 30,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: MerchantStyles.body.copyWith(
              color: MerchantStyles.cream,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              homeHeroImage,
              height: 100,
              fit: BoxFit.cover,
              // Tetap rapi walau file foto belum ditambahkan.
              errorBuilder: (context, error, stackTrace) => Container(
                height: 100,
                color: MerchantStyles.action,
                alignment: Alignment.center,
                child: const Icon(
                  Icons.bakery_dining_outlined,
                  size: 48,
                  color: MerchantStyles.lime,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
