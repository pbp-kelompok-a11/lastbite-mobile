import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';

import '../../../widgets/app_bottom_nav.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';

const orderInk = AppTheme.inkColor;
const orderGreen = AppTheme.seedColor;
const orderCream = AppTheme.creamBackground;
const orderPill = AppTheme.tint;
const orderLime = AppTheme.accent;
const orderLine = AppTheme.borderColor;
const orderMuted = AppTheme.muted;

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
      appBar: AppHeader(
        title: title,
        enabled: !busy,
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
          ? AppBottomNav(
              currentId: 'order',
              enabled: !busy,
              reopenCurrent: !mainPage,
            )
          : null,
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
