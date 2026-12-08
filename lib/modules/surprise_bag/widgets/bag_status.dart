import 'package:flutter/material.dart';

import 'bag_styles.dart';

/// Kotak status halaman: sedang memuat, kosong, atau gagal (dengan "Coba lagi").
class BagStatusBox extends StatelessWidget {
  const BagStatusBox.loading({super.key, this.label = 'Memuat Surprise Bag'})
      : message = null,
        icon = null,
        onRetry = null;

  const BagStatusBox.message(
    this.message, {
    super.key,
    this.icon = Icons.shopping_bag_outlined,
    this.onRetry,
  }) : label = '';

  final String label;
  final String? message;
  final IconData? icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = message;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      decoration: BagStyles.card,
      alignment: Alignment.center,
      child: text == null
          ? CircularProgressIndicator(
              color: BagStyles.green,
              semanticsLabel: label,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Icon(icon, color: BagStyles.muted, size: 30),
                const SizedBox(height: 8),
                Text(text, style: BagStyles.body, textAlign: TextAlign.center),
                if (onRetry != null) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Coba lagi'),
                    style: TextButton.styleFrom(
                      foregroundColor: BagStyles.green,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

/// Chip berbentuk pil, misalnya "Semua", "Kategori", atau "Filter (2)".
class BagPill extends StatelessWidget {
  const BagPill({
    super.key,
    required this.label,
    this.selected = false,
    this.icon,
    this.trailingIcon,
    this.onTap,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : BagStyles.ink;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? BagStyles.ink : BagStyles.pill,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: foreground),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BagStyles.body.copyWith(
                      color: foreground,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 3),
                  Icon(trailingIcon, size: 16, color: foreground),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}