import 'package:flutter/material.dart';

import 'eco_impact_theme.dart';

/// Kumpulan tampilan kondisi antarmuka: loading, kosong (empty), dan error.
class EcoLoadingView extends StatelessWidget {
  const EcoLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: CircularProgressIndicator(color: EcoImpactTheme.primaryGreen),
      ),
    );
  }
}

class EcoEmptyView extends StatelessWidget {
  final String title;
  final String subtitle;

  const EcoEmptyView({
    super.key,
    this.title = 'Belum ada catatan dampak',
    this.subtitle =
        'Belum ada riwayat penyelamatan makanan pada periode ini.',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: EcoImpactTheme.cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: EcoImpactTheme.softGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.eco_outlined,
              color: EcoImpactTheme.primaryGreen,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: EcoImpactTheme.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: EcoImpactTheme.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class EcoErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const EcoErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: EcoImpactTheme.cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: EcoImpactTheme.dangerRed,
            size: 36,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: EcoImpactTheme.bodyMuted.copyWith(
              color: EcoImpactTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba lagi'),
            style: OutlinedButton.styleFrom(
              foregroundColor: EcoImpactTheme.primaryGreen,
              side: const BorderSide(color: EcoImpactTheme.primaryGreen),
            ),
          ),
        ],
      ),
    );
  }
}