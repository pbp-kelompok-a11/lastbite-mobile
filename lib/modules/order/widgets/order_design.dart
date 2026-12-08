import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/app_navigator.dart';
import '../../../widgets/app_drawer.dart';
import '../../module_registry.dart';

const orderInk = Color(0xff1f4d39);
const orderGreen = Color(0xff2f694f);
const orderCream = Color(0xfffffefa);
const orderPill = Color(0xffedf3e9);
const orderLime = Color(0xffdff078);
const orderLine = Color(0xffdee5da);
const orderMuted = Color(0xff69736a);

const orderBody = TextStyle(
  fontFamily: 'Plus Jakarta Sans',
  fontSize: 14,
  color: orderInk,
);
const orderSmall = TextStyle(
  fontFamily: 'Plus Jakarta Sans',
  fontSize: 12,
  color: orderGreen,
);
const orderTitle = TextStyle(
  fontFamily: 'DM Serif Display',
  fontSize: 32,
  height: 1.375,
  color: orderInk,
);
final orderStrong =
    orderBody.copyWith(fontSize: 16, fontWeight: FontWeight.w700);

class OrderScaffold extends StatelessWidget {
  const OrderScaffold({
    super.key,
    required this.title,
    required this.body,
    this.mainPage = false,
    this.showNavigation = true,
    this.busy = false,
  });

  final String title;
  final Widget body;
  final bool mainPage;
  final bool showNavigation;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: orderCream,
      drawer: const AppDrawer(currentId: 'order'),
      appBar: AppBar(
        toolbarHeight: 64,
        backgroundColor: orderCream,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 72,
        titleSpacing: 3,
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: mainPage ? 'Menu modul' : 'Kembali',
            onPressed: busy
                ? null
                : () => mainPage
                    ? Scaffold.of(context).openDrawer()
                    : Navigator.maybePop(context),
            icon: _icon(mainPage ? 'leaf' : 'back'),
          ),
        ),
        title: Text(title,
            style: orderBody.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
            )),
        actions: [
          Builder(
            builder: (context) => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                tooltip: 'Menu akun dan modul',
                onPressed:
                    busy ? null : () => Scaffold.of(context).openDrawer(),
                icon: _icon('profile'),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        bottom: !showNavigation,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: body,
          ),
        ),
      ),
      bottomNavigationBar: showNavigation
          ? SafeArea(
              top: false,
              child: _OrderNavigation(mainPage: mainPage, busy: busy))
          : null,
    );
  }
}

Widget _icon(String name) => SvgPicture.asset('assets/order/$name.svg');

class _OrderNavigation extends StatelessWidget {
  const _OrderNavigation({required this.mainPage, required this.busy});

  final bool mainPage;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    const items = [
      ('home', 'Beranda', 'home'),
      ('surprise_bag', 'Paket', 'bag'),
      ('order', 'Pesanan', 'orders'),
      ('community', 'Komunitas', 'community'),
      ('eco_impact', 'Dampak', 'leaf'),
    ];
    final navigator = Navigator.of(context);
    return SizedBox(
      height: 80,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            for (final (id, label, icon) in items)
              Expanded(
                child: Semantics(
                  selected: id == 'order',
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: busy || (mainPage && id == 'order')
                        ? null
                        : () {
                            if (id == 'home') {
                              AppNavigator.goHome(navigator);
                            } else {
                              AppNavigator.openModule(
                                navigator,
                                appModules.firstWhere((item) => item.id == id),
                              );
                            }
                          },
                    child: Ink(
                      decoration: BoxDecoration(
                        color: id == 'order' ? orderLime : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _icon(icon),
                          const SizedBox(height: 4),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: orderBody.copyWith(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class OrderButton extends StatelessWidget {
  const OrderButton(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 52),
            backgroundColor: orderGreen,
            foregroundColor: Colors.white,
            textStyle: orderStrong,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(label, textAlign: TextAlign.center),
        ),
      );
}

class OrderPanel extends StatelessWidget {
  const OrderPanel({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(12)),
        child: child,
      );
}

InputDecoration orderInput(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: orderBody.copyWith(color: orderMuted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: orderLine),
      ),
    );
