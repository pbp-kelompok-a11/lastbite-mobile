import 'package:flutter/material.dart';

/// Tema global aplikasi LastBite Mobile
class AppTheme {
  AppTheme._();

  static const Color seedColor = Color(0xFF18573E);
  static const Color inkColor = Color(0xFF142E24);
  static const Color creamBackground = Color(0xFFF7F4EB);
  static const Color borderColor = Color(0xFFDBDFD2);
  static const Color tint = Color(0xFFE3EDE2);
  static const Color accent = Color(0xFFFFD69B);
  static const Color navigationSelected = Color(0xFFDCEB8B);
  static const Color muted = Color(0xFF505E54);
  static const Color danger = Color(0xFF9A372D);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      surface: creamBackground,
    ).copyWith(
      primary: seedColor,
      onPrimary: Colors.white,
      onSurface: inkColor,
      onSurfaceVariant: muted,
      primaryContainer: tint,
      onPrimaryContainer: inkColor,
      outlineVariant: borderColor,
      error: danger,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Plus Jakarta Sans',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: creamBackground,
      dividerColor: borderColor,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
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
