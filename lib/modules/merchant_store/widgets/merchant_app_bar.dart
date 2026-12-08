import 'package:flutter/material.dart';

import 'merchant_styles.dart';

AppBar buildMerchantAppBar(BuildContext context, {bool showMenu = true}) {
  final canGoBack = Navigator.canPop(context);
  final buttonStyle = IconButton.styleFrom(
    backgroundColor: MerchantStyles.pill,
    foregroundColor: MerchantStyles.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
  );
  return AppBar(
    backgroundColor: MerchantStyles.cream,
    surfaceTintColor: Colors.transparent,
    automaticallyImplyLeading: false,
    centerTitle: true,
    titleSpacing: 0,
    title: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: MerchantStyles.maxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MerchantStyles.horizontalPadding,
        ),
        child: Row(
          children: [
            if (canGoBack) ...[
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
                'Merchant Store',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MerchantStyles.body.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (showMenu)
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Menu akun dan modul',
                  icon: const Icon(Icons.person_outline, size: 21),
                  style: buttonStyle,
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}