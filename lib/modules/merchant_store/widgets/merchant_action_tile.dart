import 'package:flutter/material.dart';

import 'merchant_styles.dart';

/// Kartu aksi berikon di halaman Kelola toko,
/// misalnya "Edit profil toko" atau "Hapus toko".
class MerchantActionTile extends StatelessWidget {
  const MerchantActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// null berarti kartu sedang tidak bisa ditekan.
  final VoidCallback? onTap;

  /// Warna merah untuk aksi berbahaya seperti hapus.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? MerchantStyles.closed : MerchantStyles.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: danger
                        ? const Color(0xFFF8E5E0)
                        : MerchantStyles.pill,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: MerchantStyles.body.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: MerchantStyles.body.copyWith(
                          color: MerchantStyles.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: MerchantStyles.ink,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}