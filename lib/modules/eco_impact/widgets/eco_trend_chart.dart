import 'package:flutter/material.dart';

import '../models/impact_summary.dart';
import 'eco_impact_theme.dart';

/// Menampilkan kartu grafik batang vertikal untuk tren reduksi CO2 6 bulan terakhir.
/// Tinggi tiap batang dihitung proporsional berdasarkan field 'percent' dari backend.
class EcoTrendChart extends StatelessWidget {
  final List<MonthlyTrend> trends;

  const EcoTrendChart({super.key, required this.trends});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: EcoImpactTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tren karbon', style: EcoImpactTheme.sectionTitle),
          const SizedBox(height: 2),
          Text(
            '6 bulan terakhir · estimasi kg CO2',
            style: EcoImpactTheme.bodyMuted.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 112,
            child: trends.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada data tren bulanan',
                      style: EcoImpactTheme.bodyMuted,
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: trends.map((item) {
                      final bool hasValue = item.carbonKg > 0;
                      // Pastikan batang yang bernilai > 0 tetap terlihat minimal 14px
                      final double barHeight = hasValue
                          ? (item.percent.clamp(16, 100) / 100.0) * 76.0
                          : 8.0;

                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (hasValue)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  EcoImpactTheme.formatDecimalId(item.carbonKg),
                                  style: const TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: EcoImpactTheme.primaryGreen,
                                  ),
                                ),
                              ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              width: 24,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: hasValue
                                    ? EcoImpactTheme.primaryGreen
                                    : EcoImpactTheme.inactiveBar,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.label,
                              style: EcoImpactTheme.bodyMuted.copyWith(
                                fontSize: 11,
                                fontWeight: hasValue
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: hasValue
                                    ? EcoImpactTheme.textPrimary
                                    : EcoImpactTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}