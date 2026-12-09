import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../auth/screens/account_page.dart';
import '../auth/services/auth_service.dart';
import '../core/app_navigator.dart';
import '../core/app_theme.dart';
import '../modules/app_module.dart';
import '../modules/merchant_store/widgets/merchant_styles.dart';
import '../modules/module_registry.dart';

/// Panel akun dan menu yang dipakai di Beranda dan semua halaman modul.
/// Dibuka dari tombol profil. Isi menu modul diambil dari [appModules].
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.currentId});

  /// ID halaman yang sedang dibuka ([AppNavigator.homeId] atau id modul).
  final String currentId;

  void _openHome(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.pop(); // tutup drawer
    if (currentId != AppNavigator.homeId) AppNavigator.goHome(navigator);
  }

  void _openModule(BuildContext context, AppModule module) {
    final navigator = Navigator.of(context);
    navigator.pop(); // tutup drawer
    if (currentId != module.id) AppNavigator.openModule(navigator, module);
  }

  void _logout(BuildContext context) {
    final pageContext = Scaffold.of(context).context;
    Navigator.of(context).pop(); // tutup drawer
    AccountPage.confirmLogout(pageContext);
  }

  void _login(BuildContext context) {
    Navigator.of(context).pop(); // tutup drawer
    AuthService.openLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    return Drawer(
      backgroundColor: MerchantStyles.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: _AccountCard(request: request),
            ),
            Expanded(
              // SingleChildScrollView (bukan ListView) supaya semua menu
              // selalu dibangun, walau panel pendek karena ada bar bawah.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DrawerTile(
                      icon: Icons.home_outlined,
                      title: 'Beranda',
                      selected: currentId == AppNavigator.homeId,
                      onTap: () => _openHome(context),
                    ),
                    _DrawerTile(
                      icon: Icons.person_outline,
                      title: 'Pengaturan akun',
                      onTap: () {
                        final pageContext = Scaffold.of(context).context;
                        Navigator.of(context).pop();
                        AccountPage.open(pageContext);
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                      child: Text(
                        'MODUL',
                        style: MerchantStyles.body.copyWith(
                          color: MerchantStyles.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    for (final module in appModules)
                      _DrawerTile(
                        icon: module.icon,
                        title: module.title,
                        subtitle: module.description,
                        selected: currentId == module.id,
                        onTap: () => _openModule(context, module),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: MerchantStyles.line),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _DrawerTile(
                icon: request.loggedIn ? Icons.logout : Icons.login,
                title: request.loggedIn ? 'Logout' : 'Masuk',
                danger: request.loggedIn,
                onTap: () =>
                    request.loggedIn ? _logout(context) : _login(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu hijau tua di atas panel: logo, sapaan, dan peran akun.
class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.request});

  final CookieRequest request;

  String get _roleLabel {
    if (!request.loggedIn) return 'Guest';
    return switch (request.jsonData['role']) {
      'merchant' => 'Merchant',
      'customer' => 'Customer',
      _ => 'Pengguna',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MerchantStyles.ink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: MerchantStyles.action,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.eco_outlined,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'LastBite',
                style: MerchantStyles.body.copyWith(
                  color: MerchantStyles.cream,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Satu baris saja supaya kartu tetap pendek dan menu punya ruang.
          Text(
            'Halo, ${AuthService.username(request)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MerchantStyles.heading.copyWith(
              color: MerchantStyles.cream,
              fontSize: 22,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: MerchantStyles.lime,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _roleLabel,
              style: MerchantStyles.body.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu baris menu di panel. Menu aktif diberi latar lime.
class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle = '',
    this.selected = false,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = danger ? MerchantStyles.closed : MerchantStyles.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        onTap: onTap,
        selected: selected,
        selectedTileColor: AppTheme.navigationSelected,
        selectedColor: MerchantStyles.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: selected ? MerchantStyles.cream : MerchantStyles.pill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: MerchantStyles.body.copyWith(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle.isEmpty
            ? null
            : Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MerchantStyles.body.copyWith(
                  color: MerchantStyles.muted,
                  fontSize: 11,
                ),
              ),
      ),
    );
  }
}
