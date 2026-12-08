import 'package:flutter/material.dart';

import 'eco_impact_theme.dart';

/// Widget tombol filter periode ('Minggu' / 'Bulan') bergaya pill
/// untuk mengganti rentang waktu metrik dan daftar log.
class EcoPeriodFilter extends StatelessWidget {
  final String selectedPeriod; // 'weekly' atau 'monthly'
  final ValueChanged<String> onPeriodChanged;

  const EcoPeriodFilter({
    super.key,
    required this.selectedPeriod,
    required this.onPeriodChanged,
  });
  
  @override
  Widget build(BuildContext context) {
    // Memakai Wrap agar tombol filter otomatis turun baris pada layar kecil / font besar
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _PeriodChip(
          label: 'Minggu',
          isActive: selectedPeriod == 'weekly',
          onTap: () => onPeriodChanged('weekly'),
        ),
        _PeriodChip(
          label: 'Bulan',
          isActive: selectedPeriod == 'monthly',
          onTap: () => onPeriodChanged('monthly'),
        ),
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? EcoImpactTheme.primaryGreen
              : EcoImpactTheme.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? EcoImpactTheme.primaryGreen
                : EcoImpactTheme.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : EcoImpactTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}