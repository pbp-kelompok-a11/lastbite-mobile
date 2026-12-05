import 'package:flutter/material.dart';

import 'community_styles.dart';

AppBar buildCommunityAppBar(BuildContext context,
    {bool accountEnabled = true}) {
  final canGoBack = Navigator.canPop(context);
  final buttonStyle = IconButton.styleFrom(
    backgroundColor: CommunityStyles.pill,
    foregroundColor: CommunityStyles.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
  );
  return AppBar(
    backgroundColor: CommunityStyles.cream,
    surfaceTintColor: Colors.transparent,
    automaticallyImplyLeading: false,
    centerTitle: true,
    titleSpacing: 0,
    title: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: CommunityStyles.maxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: CommunityStyles.horizontalPadding,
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
                'Community',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CommunityStyles.body.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Menu akun dan modul',
                icon: const Icon(Icons.person_outline, size: 21),
                style: buttonStyle,
                onPressed: accountEnabled
                    ? () => Scaffold.of(context).openDrawer()
                    : null,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
