import 'package:flutter/material.dart';

import '../modules/app_module.dart';
import '../widgets/module_shell.dart';

/// Helper navigasi supaya perilaku drawer, bar bawah, dan menu Beranda
/// konsisten: Beranda selalu jadi halaman paling bawah, dan paling banyak
/// ada satu halaman modul di atasnya (tombol back selalu kembali ke Beranda).
class AppNavigator {
  AppNavigator._();

  static const String homeId = 'home';

  /// Buka halaman utama sebuah modul. Halaman dibungkus bar navigasi bawah,
  /// kecuali modul yang sudah punya bar bawah sendiri.
  static void openModule(NavigatorState navigator, AppModule module) {
    if (module.hasOwnBottomNav) {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: module.pageBuilder,
          settings: RouteSettings(name: module.id),
        ),
        (route) => route.isFirst,
      );
      return;
    }
    openPage(navigator, id: module.id, builder: module.pageBuilder);
  }

  /// Buka halaman tingkat atas (misalnya Kelola toko) dengan bar navigasi
  /// bawah. Future selesai saat halaman ditutup.
  static Future<void> openPage(
    NavigatorState navigator, {
    required String id,
    required WidgetBuilder builder,
  }) {
    return navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) => ModuleShell(
          currentId: id,
          child: builder(context),
        ),
        settings: RouteSettings(name: id),
      ),
      (route) => route.isFirst,
    );
  }

  /// Kembali ke Beranda.
  static void goHome(NavigatorState navigator) {
    navigator.popUntil((route) => route.isFirst);
  }
}