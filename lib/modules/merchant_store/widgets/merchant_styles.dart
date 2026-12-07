import 'package:flutter/material.dart';

abstract final class MerchantStyles {
  static const maxWidth = 560.0;
  static const horizontalPadding = 20.0;

  static const ink = Color(0xFF123F32);
  static const action = Color(0xFF1E6B50);
  static const muted = Color(0xFF606B65);
  static const cream = Color(0xFFFFFEFA);
  static const line = Color(0xFFE2E7DF);
  static const pill = Color(0xFFE8F2DD);
  static const lime = Color(0xFFDCEB8B);
  static const open = Color(0xFF2E7D57);
  static const closed = Color(0xFFA14B3B);
  static const star = Color(0xFF795418);

  static const heading = TextStyle(
    fontFamily: 'DM Serif Display',
    color: ink,
  );
  static const body = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    color: ink,
    fontSize: 13,
    height: 1.4,
  );

  static const cardRadius = BorderRadius.all(Radius.circular(17));

  static const card = BoxDecoration(
    color: Colors.white,
    border: Border.fromBorderSide(BorderSide(color: line)),
    borderRadius: cardRadius,
  );
}

/// Helper format teks berbahasa Indonesia (koma desimal, titik ribuan).
abstract final class MerchantFormat {
  /// 4.8 -> "4,8"
  static String rating(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

  /// 0.83 -> "0,8 km", 12.4 -> "12 km"
  static String distance(double km) {
    if (km >= 10) return '${km.round()} km';
    return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  /// "20:00" -> "20.00"
  static String time(String value) => value.replaceAll(':', '.');

  /// 20000 -> "Rp20.000"
  static String rupiah(double value) {
    final digits = value.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return 'Rp$buffer';
  }
}