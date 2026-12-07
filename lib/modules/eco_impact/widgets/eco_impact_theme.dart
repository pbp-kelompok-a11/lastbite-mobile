import 'package:flutter/material.dart';

/// Palet warna, tipografi, dan formatter khusus modul Eco Impact
/// yang diselaraskan dengan rancangan Figma LastBite Mobile.
class EcoImpactTheme {
  EcoImpactTheme._();

  // Warna utama LastBite Eco Impact
  static const Color pageBackground = Color(0xFFF9FAF8);
  static const Color cardBackground = Colors.white;
  static const Color primaryGreen = Color(0xFF1B5E3A);
  static const Color darkGreen = Color(0xFF14472B);
  static const Color softGreen = Color(0xFFE7F2EA);
  static const Color softGreenBorder = Color(0xFFD0E3D5);
  static const Color cardBorder = Color(0xFFE5EBE6);
  static const Color inactiveBar = Color(0xFFE9EFEA);
  static const Color textPrimary = Color(0xFF18241C);
  static const Color textMuted = Color(0xFF5F6D63);
  static const Color dangerRed = Color(0xFFC62828);
  static const Color dangerSoft = Color(0xFFFBEAEA);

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