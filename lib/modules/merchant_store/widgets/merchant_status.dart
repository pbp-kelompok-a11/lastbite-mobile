import 'package:flutter/material.dart';

import 'merchant_styles.dart';

/// Kotak status (memuat, kosong, gagal) yang dipakai semua halaman modul.
class MerchantStatusBox extends StatelessWidget {
  const MerchantStatusBox.loading({super.key, this.label = 'Memuat data toko'})
      : message = null,
        onRetry = null;

  const MerchantStatusBox.message(this.message, {super.key, this.onRetry})
      : label = '';

  final String label;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = message;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: MerchantStyles.card,
      alignment: Alignment.center,
      child: text == null
          ? CircularProgressIndicator(
              color: MerchantStyles.ink,
              semanticsLabel: label,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: MerchantStyles.body,
                  textAlign: TextAlign.center,
                ),
                if (onRetry != null)
                  TextButton(
                    onPressed: onRetry,
                    child: const Text('Coba lagi'),
                  ),
              ],
            ),
    );
  }
}

/// Label kecil berbentuk pil, misalnya tab "Daftar" atau status toko.
class MerchantPill extends StatelessWidget {
  const MerchantPill({
    super.key,
    required this.label,
    this.selected = false,
    this.icon,
    this.onTap,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? MerchantStyles.cream : MerchantStyles.ink;
    final iconData = icon;
    return Material(
      color: selected ? MerchantStyles.ink : MerchantStyles.pill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (iconData != null) ...[
                Icon(iconData, size: 15, color: foreground),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  label,
                  style: MerchantStyles.body.copyWith(
                    color: foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}