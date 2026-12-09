import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../core/app_navigator.dart';
import '../core/app_theme.dart';
import '../modules/merchant_store/screens/manage_store_page.dart';
import '../modules/merchant_store/widgets/merchant_styles.dart';
import '../modules/module_registry.dart';

/// Satu menu di bar bawah.
class _NavEntry {
  const _NavEntry(this.id, this.label, this.icon);

  /// [AppNavigator.homeId], id modul, atau [AppBottomNav.manageStoreId].
  final String id;
  final String label;
  final IconData icon;
}

/// Bar navigasi bawah sesuai Figma. Isinya berbeda untuk Guest,
/// Customer, dan Merchant, dan dipakai di Beranda serta halaman utama
/// setiap modul (lihat [AppNavigator.openModule]).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentId,
    this.enabled = true,
    this.reopenCurrent = false,
  });

  /// Halaman yang sedang dibuka; menu dengan id ini disorot.
  final String currentId;

  final bool enabled;

  /// Halaman detail bisa membuka kembali halaman utama dari menu aktif.
  final bool reopenCurrent;

  /// Menu "Toko" untuk merchant membuka halaman Kelola toko.
  static const manageStoreId = 'manage_store';

  static const _home = _NavEntry(
    AppNavigator.homeId,
    'Beranda',
    Icons.home_outlined,
  );
  static const _community = _NavEntry(
    'community',
    'Komunitas',
    Icons.forum_outlined,
  );
  static const _orders = _NavEntry(
    'order',
    'Pesanan',
    Icons.receipt_long_outlined,
  );
  static const _stores = _NavEntry(
    'merchant_store',
    'Toko',
    Icons.storefront_outlined,
  );

  List<_NavEntry> _entriesFor(CookieRequest request) {
    if (!request.loggedIn) {
      return const [
        _home,
        _NavEntry('surprise_bag', 'Paket', Icons.shopping_bag_outlined),
        _stores,
        _community,
      ];
    }
    if (request.jsonData['role'] == 'merchant') {
      return const [
        _home,
        _NavEntry(manageStoreId, 'Toko', Icons.storefront_outlined),
        _NavEntry('surprise_bag', 'My Bags', Icons.shopping_bag_outlined),
        _orders,
        _community,
      ];
    }
    return const [
      _home,
      _NavEntry('surprise_bag', 'Paket', Icons.shopping_bag_outlined),
      _stores,
      _orders,
      _community,
      _NavEntry('eco_impact', 'Dampak', Icons.eco_outlined),
    ];
  }

  bool _isSelected(_NavEntry entry) {
    if (entry.id == currentId) return true;
    // Merchant yang membuka direktori toko tetap berada di menu "Toko".
    return entry.id == manageStoreId && currentId == 'merchant_store';
  }

  void _open(BuildContext context, String id) {
    final navigator = Navigator.of(context);
    if (id == AppNavigator.homeId) {
      AppNavigator.goHome(navigator);
      return;
    }
    if (id == manageStoreId) {
      AppNavigator.openPage(
        navigator,
        id: manageStoreId,
        builder: (_) => const ManageStorePage(),
      );
      return;
    }
    for (final module in appModules) {
      if (module.id == id) {
        AppNavigator.openModule(navigator, module);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: MerchantStyles.line)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: MerchantStyles.maxWidth),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  for (final entry in _entriesFor(request))
                    Expanded(
                      child: _NavButton(
                        entry: entry,
                        selected: _isSelected(entry),
                        onTap: !enabled ||
                                (entry.id == currentId && !reopenCurrent)
                            ? null
                            : () => _open(context, entry.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final _NavEntry entry;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppTheme.navigationSelected : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(entry.icon, size: 20, color: MerchantStyles.ink),
                  const SizedBox(height: 4),
                  // Label diperkecil otomatis supaya tidak meluber di layar sempit.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      entry.label,
                      maxLines: 1,
                      style: MerchantStyles.body.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
