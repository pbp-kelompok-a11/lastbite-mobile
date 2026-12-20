import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';

String formatCommunityDate(DateTime date, {bool includeYear = true}) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  // Ubah waktu dari server ke waktu perangkat dulu karena tanggalnya bisa berbeda.
  final local = date.toLocal();
  final year = includeYear ? ' ${local.year}' : '';
  return '${local.day} ${months[local.month - 1]}$year';
}

/// Gaya yang dipakai bersama di Community.
/// Warna utama mengikuti tema aplikasi.
abstract final class CommunityStyles {
  static const maxWidth = 560.0;
  static const horizontalPadding = 20.0;

  static const ink = AppTheme.inkColor;
  static const action = AppTheme.seedColor;
  static const muted = AppTheme.muted;
  static const cream = AppTheme.creamBackground;
  static const line = AppTheme.borderColor;
  static const pill = AppTheme.tint;
  static const foodHack = Color(0xFFFCF0E0);
  static const review = Color(0xFFFFF1CC);
  static const rating = Color(0xFF795418);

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

  // Filter, form, dan kolom komentar memakai garis tepi yang sama.
  static const inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide: BorderSide(color: line),
  );

  static const cardRadius = BorderRadius.all(Radius.circular(17));

  static const card = BoxDecoration(
    color: Colors.white,
    border: Border.fromBorderSide(BorderSide(color: line)),
    borderRadius: cardRadius,
  );
}
