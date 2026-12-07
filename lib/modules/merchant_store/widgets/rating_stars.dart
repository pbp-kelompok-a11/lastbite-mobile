import 'package:flutter/material.dart';

import 'merchant_styles.dart';

/// Lima bintang yang bisa diketuk untuk memberi rating 1-5.
/// [value] 0 berarti belum memberi rating.
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.value,
    required this.onSelected,
    this.size = 32,
  });

  final int value;

  /// null berarti bintang sedang tidak bisa diketuk (misalnya saat menyimpan).
  final ValueChanged<int>? onSelected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final select = onSelected;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          IconButton(
            tooltip: 'Beri $star bintang',
            visualDensity: VisualDensity.compact,
            onPressed: select == null ? null : () => select(star),
            icon: Icon(
              star <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: MerchantStyles.star,
            ),
          ),
      ],
    );
  }
}