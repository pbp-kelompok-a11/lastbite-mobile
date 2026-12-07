import 'package:flutter/material.dart';

import '../models/impact_summary.dart';
import 'eco_impact_theme.dart';

/// Kartu status level gamifikasi (Seedling Saver -> Planet Protector)
/// yang merender progres persentase dan target bag langsung dari backend.
class EcoLevelCard extends StatelessWidget {
  final GamificationLevel level;

  const EcoLevelCard({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final double progressValue = (level.progressPct.clamp(0, 100)) / 100.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: EcoImpactTheme.cardDecoration(
        color: EcoImpactTheme.softGreen,
        borderColor: EcoImpactTheme.softGreenBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: EcoImpactTheme.primaryGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Level ${level.number}',
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  level.name,
                  style: EcoImpactTheme.sectionTitle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${level.currentBags}/${level.targetBags} bag',
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: EcoImpactTheme.primaryGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressValue,
              minHeight: 8,
              backgroundColor: Colors.white,
              valueColor: const AlwaysStoppedAnimation<Color>(
                EcoImpactTheme.primaryGreen,
              ),
            ),
          ),
          if (level.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              level.description,
              style: EcoImpactTheme.bodyMuted.copyWith(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}