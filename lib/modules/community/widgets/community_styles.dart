import 'package:flutter/material.dart';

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
  final local = date.toLocal();
  final year = includeYear ? ' ${local.year}' : '';
  return '${local.day} ${months[local.month - 1]}$year';
}

/// Warna dan tipografi yang dipakai bersama oleh layar Community.
abstract final class CommunityStyles {
  static const maxWidth = 560.0;
  static const horizontalPadding = 20.0;

  static const ink = Color(0xFF123F32);
  static const action = Color(0xFF30664F);
  static const muted = Color(0xFF606B65);
  static const cream = Color(0xFFFFFEFA);
  static const line = Color(0xFFE2E7DF);
  static const pill = Color(0xFFE8F2DD);
  static const foodHack = Color(0xFFFCF0E0);
  static const review = Color(0xFFFFF1CC);
  static const rating = Color(0xFF795418);
  static const selectedNavigation = Color(0xFFDFF078);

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
