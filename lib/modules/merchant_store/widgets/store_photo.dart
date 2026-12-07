import 'package:flutter/material.dart';

import 'merchant_styles.dart';

/// Foto toko atau paket. Jika URL kosong atau gagal dimuat,
/// tampilkan ikon pengganti supaya tata letak tetap rapi.
class StorePhoto extends StatelessWidget {
  const StorePhoto({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.radius = 12,
    this.icon = Icons.storefront_outlined,
  });

  final String? url;
  final double? width;
  final double? height;
  final double radius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: MerchantStyles.pill,
      alignment: Alignment.center,
      child: Icon(icon, color: MerchantStyles.ink, size: 28),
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