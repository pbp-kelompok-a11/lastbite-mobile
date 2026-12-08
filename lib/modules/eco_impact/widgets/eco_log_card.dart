import 'package:flutter/material.dart';

import '../models/impact_log.dart';
import 'eco_impact_theme.dart';

/// Kartu ringkas satu catatan ImpactLog pada daftar Riwayat Dampak.
/// Membedakan secara visual log 'Otomatis' (Order) dan 'Manual'.
class ImpactLogCard extends StatelessWidget {
  final ImpactLog log;
  final VoidCallback onTap;

  const ImpactLogCard({
    super.key,
    required this.log,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final String sourceLabel = log.isOrder ? 'Otomatis' : 'Manual';
    final String moneyText = EcoImpactTheme.formatRupiah(log.moneySaved);

    return Material(
      color: EcoImpactTheme.cardBackground,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: EcoImpactTheme.cardDecoration(),
          child: Row(
            children: [
              // Ikon pembeda sumber log: keranjang belanja untuk Order, daun untuk Manual
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: EcoImpactTheme.softGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  log.isOrder
                      ? Icons.shopping_bag_outlined
                      : Icons.eco_outlined,
                  color: EcoImpactTheme.primaryGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log.foodName,
                      style: EcoImpactTheme.sectionTitle.copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${log.shortDate} · $sourceLabel · ${log.quantity} paket · $moneyText',
                      style: EcoImpactTheme.bodyMuted.copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: EcoImpactTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}