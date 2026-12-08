import 'package:flutter/material.dart';

import 'app_bottom_nav.dart';

/// Membungkus halaman utama modul dengan bar navigasi bawah,
/// tanpa perlu mengubah kode halaman modul itu sendiri.
class ModuleShell extends StatelessWidget {
  const ModuleShell({super.key, required this.currentId, required this.child});

  final String currentId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: AppBottomNav(currentId: currentId),
    );
  }
}