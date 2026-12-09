import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';

/// Palet warna, tipografi, dan formatter khusus modul Eco Impact
/// yang diselaraskan dengan rancangan Figma LastBite Mobile.
class EcoImpactTheme {
  EcoImpactTheme._();

  // Warna utama LastBite Eco Impact
  static const Color pageBackground = AppTheme.creamBackground;
  static const Color cardBackground = Colors.white;
  static const Color primaryGreen = AppTheme.seedColor;
  static const Color darkGreen = AppTheme.inkColor;
  static const Color softGreen = AppTheme.tint;
  static const Color softGreenBorder = AppTheme.borderColor;
  static const Color cardBorder = AppTheme.borderColor;
  static const Color inactiveBar = Color(0xFFE9EFEA);
  static const Color textPrimary = AppTheme.inkColor;
  static const Color textMuted = AppTheme.muted;
  static const Color dangerRed = AppTheme.danger;
  static const Color dangerSoft = Color(0xFFFBEAEA);

  static EdgeInsets pagePadding(BuildContext context) {
    final horizontal = (MediaQuery.sizeOf(context).width - 520) / 2;
    final gutter = horizontal < 20 ? 20.0 : horizontal;
    return EdgeInsets.fromLTRB(gutter, 8, gutter, 28);
  }

  // Tipografi (memakai font asset proyek)
  static const TextStyle displayTitle = TextStyle(
    fontFamily: 'DM Serif Display',
    fontSize: 32,
    height: 1.15,
    color: textPrimary,
  );

  static const TextStyle metricValue = TextStyle(
    fontFamily: 'DM Serif Display',
    fontSize: 22,
    height: 1.2,
    color: textPrimary,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 13,
    color: textMuted,
  );

  static BoxDecoration cardDecoration({Color? color, Color? borderColor}) {
    return BoxDecoration(
      color: color ?? cardBackground,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: borderColor ?? cardBorder),
    );
  }

  /// Format angka desimal dengan koma (contoh: 2.4 -> "2,4", 0.30 -> "0,30").
  static String formatDecimalId(double value, {int decimals = 1}) {
    return value.toStringAsFixed(decimals).replaceAll('.', ',');
  }

  /// Format nominal Rupiah dengan pemisah titik (contoh: 140000 -> "Rp140.000").
  static String formatRupiah(num amount) {
    final int rounded = amount.round();
    final bool negative = rounded < 0;
    final String digits = rounded.abs().toString();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final int fromRight = digits.length - i;
      buffer.write(digits[i]);
      if (fromRight > 1 && fromRight % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${negative ? '-' : ''}Rp${buffer.toString()}';
  }
}
