import 'package:flutter/material.dart';

/// Warna, huruf, dan dekorasi modul Surprise Bag.
/// Palet sama dengan website LastBite (navbar_lb.css) dan desain Figma.
abstract final class BagStyles {
  static const maxWidth = 560.0;
  static const horizontalPadding = 20.0;

  static const green = Color(0xFF20805B);
  static const ink = Color(0xFF123F32);
  static const muted = Color(0xFF606B65);
  static const cream = Color(0xFFFFFEFA);
  static const line = Color(0xFFE2E7DF);
  static const pill = Color(0xFFE8F2DD);
  static const lime = Color(0xFFDFF078);
  static const danger = Color(0xFFA14B3B);

  static const heading = TextStyle(fontFamily: 'DM Serif Display', color: ink);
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

  /// Kotak input putih bergaris tipis, dipakai pencarian dan form.
  static InputDecoration input({String? hint, Widget? prefixIcon}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: line),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: body.copyWith(color: muted),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: green, width: 1.4),
      ),
    );
  }

  /// Tombol utama hijau ("Terapkan filter", "Reservasi").
  static final ButtonStyle primaryButton = FilledButton.styleFrom(
    backgroundColor: green,
    foregroundColor: Colors.white,
    minimumSize: const Size.fromHeight(48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    textStyle: body.copyWith(fontWeight: FontWeight.w600, fontSize: 14),
  );

  /// Tombol kedua berlatar hijau muda ("Reset filter").
  static final ButtonStyle secondaryButton = FilledButton.styleFrom(
    backgroundColor: pill,
    foregroundColor: ink,
    minimumSize: const Size.fromHeight(48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    textStyle: body.copyWith(fontWeight: FontWeight.w600, fontSize: 14),
  );
}