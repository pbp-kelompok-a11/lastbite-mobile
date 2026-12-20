import 'package:flutter/material.dart';

import 'community_styles.dart';

// Label kecil seperti Merchant dan Penulis Food Hack memakai bentuk yang sama.
class CommunityBadge extends StatelessWidget {
  const CommunityBadge(this.label, {super.key, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: CommunityStyles.body.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
