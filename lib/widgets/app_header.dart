import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Header untuk Beranda, modul, dan halaman detail LastBite.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.leading,
    this.onBack,
    this.showAccount = true,
    this.accountTooltip = 'Menu akun dan modul',
    this.onAccount,
    this.enabled = true,
    this.actions = const [],
  });

  final String title;
  final Widget? leading;
  final VoidCallback? onBack;
  final bool showAccount;
  final String accountTooltip;
  final VoidCallback? onAccount;
  final bool enabled;
  final List<Widget> actions;

  static const _background = AppTheme.creamBackground;
  static const _ink = AppTheme.inkColor;
  static const _pill = AppTheme.tint;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final buttonStyle = IconButton.styleFrom(
      backgroundColor: _pill,
      foregroundColor: _ink,
      minimumSize: const Size.square(44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    );
    final hasBack = onBack != null || Navigator.canPop(context);
    return AppBar(
      backgroundColor: _background,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      centerTitle: true,
      titleSpacing: 0,
      title: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              if (leading case final leading?) ...[
                leading,
                const SizedBox(width: 8),
              ] else if (hasBack) ...[
                IconButton(
                  tooltip: 'Kembali',
                  icon: const Icon(Icons.arrow_back, size: 20),
                  style: buttonStyle,
                  onPressed: enabled
                      ? onBack ?? () => Navigator.maybePop(context)
                      : null,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              for (final action in actions) ...[
                action,
                if (showAccount) const SizedBox(width: 8),
              ],
              if (showAccount)
                Builder(
                  builder: (context) => IconButton(
                    tooltip: accountTooltip,
                    icon: const Icon(Icons.person_outline, size: 21),
                    style: buttonStyle,
                    onPressed: enabled
                        ? onAccount ?? () => Scaffold.of(context).openDrawer()
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
