import 'package:flutter/material.dart';

import 'bag_styles.dart';

/// App bar semua halaman Surprise Bag: tombol kembali (jika ada halaman
/// sebelumnya), judul, dan tombol yang membuka drawer akun & modul.
AppBar buildBagAppBar(BuildContext context, {String title = 'LastBite'}) {
  final buttonStyle = IconButton.styleFrom(
    backgroundColor: BagStyles.pill,
    foregroundColor: BagStyles.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
  );
  return AppBar(
    backgroundColor: BagStyles.cream,
    surfaceTintColor: Colors.transparent,
    automaticallyImplyLeading: false,
    titleSpacing: BagStyles.horizontalPadding,
    title: Row(
      children: [
        if (Navigator.canPop(context)) ...[
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(Icons.arrow_back, size: 20),
            style: buttonStyle,
            onPressed: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BagStyles.body.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
    actions: [
      Builder(
        builder: (context) => IconButton(
          tooltip: 'Menu akun dan modul',
          icon: const Icon(Icons.person_outline, size: 21),
          style: buttonStyle,
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      const SizedBox(width: BagStyles.horizontalPadding - 8),
    ],
  );
}