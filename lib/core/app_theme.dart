import 'package:flutter/material.dart';

/// Tema global aplikasi LastBite Mobile
class AppTheme {
  AppTheme._();

  static const Color seedColor = Color(0xFF1E6B50);
  static const Color inkColor = Color(0xFF123F32);
  static const Color creamBackground = Color(0xFFFFFEFA);
  static const Color borderColor = Color(0xFFE2E7DF);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      surface: creamBackground,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Plus Jakarta Sans',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: creamBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: creamBackground,
        foregroundColor: inkColor,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }

  /// Dekorasi input yang seragam untuk semua form.
  static InputDecoration input({
    required String label,
    IconData? icon,
    String? hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
    );
  }
}