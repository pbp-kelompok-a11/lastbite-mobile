import 'package:flutter/material.dart';

import 'eco_impact_theme.dart';

/// Grid 2x2 yang menampilkan 4 kartu metrik utama dampak lingkungan & finansial.
/// Dapat digunakan baik untuk ringkasan dashboard maupun rincian per satu log.
class EcoMetricGrid extends StatelessWidget {
  final double foodKg;
  final double carbonKg;
  final double moneySaved;
  final int equivalentKm;
  final int decimalPlaces; // 1 untuk dashboard ('2,4 kg'), 2 untuk detail log ('0,30 kg')

  const EcoMetricGrid({
    super.key,
    required this.foodKg,
    required this.carbonKg,
    required this.moneySaved,
    required this.equivalentKm,
    this.decimalPlaces = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                value:
                    '${EcoImpactTheme.formatDecimalId(foodKg, decimals: decimalPlaces)} kg',
                label: 'Makanan diselamatkan',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                value:
                    '${EcoImpactTheme.formatDecimalId(carbonKg, decimals: decimalPlaces)} kg',
                label: 'CO2 dicegah',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                value: EcoImpactTheme.formatRupiah(moneySaved),
                label: 'Green Wallet · hemat',
                isHighlighted: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                value: '$equivalentKm km',
                label: 'Setara perjalanan',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String value;
  final String label;
  final bool isHighlighted;

  const _MetricCard({
    required this.value,
    required this.label,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: EcoImpactTheme.cardDecoration(
        color: isHighlighted
            ? EcoImpactTheme.softGreen
            : EcoImpactTheme.cardBackground,
        borderColor: isHighlighted
            ? EcoImpactTheme.softGreenBorder
            : EcoImpactTheme.cardBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: EcoImpactTheme.metricValue),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: EcoImpactTheme.bodyMuted.copyWith(fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}