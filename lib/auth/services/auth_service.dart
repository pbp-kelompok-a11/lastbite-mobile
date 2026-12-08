import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../core/api_config.dart';
import '../../home/screens/home_page.dart';
import '../screens/login_page.dart';
import '../screens/register_page.dart';
import 'session_request.dart';

/// Helper autentikasi yang dipakai di beberapa tempat (drawer, auth gate).
class AuthService {
  AuthService._();

  static const _sessionTimeout = Duration(seconds: 5);
  static String get _pendingBrowserLogoutKey =>
      'lastbite.pending_logout:${ApiConfig.baseUrl}';

  static Future<void> restoreSession(
    CookieRequest request, {
    bool usesBrowserCookies = kIsWeb,
  }) async {
    try {
      await request.init();
      if (usesBrowserCookies &&
          request.local.getBool(_pendingBrowserLogoutKey) == true) {
        // Browser masih bisa menyimpan cookie HttpOnly setelah logout offline.
        await _endServerSession(request, usesBrowserCookies: true);
        await clearLocalSession(request);
        return;
      }
      if (!usesBrowserCookies && !request.loggedIn) return;

      // Browser mengirim cookie sendiri, meski CookieRequest belum menandai login.
      final response =
          await request.get(ApiConfig.meUrl).timeout(_sessionTimeout);
      if (response is Map<String, dynamic>) {
        if (response['is_authenticated'] == true) {
          request.loggedIn = true;
          request.jsonData = response;
          return;
        }
        if (response['is_authenticated'] == false) {
          await clearLocalSession(request);
          return;
        }
      }
    } catch (_) {
      // Biarkan aplikasi terbuka saat pemeriksaan sesi tidak bisa dilakukan.
    }
    request.loggedIn = false;
    request.jsonData = {};
  }

  static Future<dynamic> signIn(
    CookieRequest request,
    String username,
    String password,
  ) async {
    final response = await request.login(ApiConfig.loginUrl, {
      'username': username,
      'password': password,
    });
    if (request.loggedIn) {
      if (kIsWeb) await request.local.remove(_pendingBrowserLogoutKey);
      if (request is SessionRequest) request.sessionChanged();
    }
    return response;
  }

  static void updateProfile(
      CookieRequest request, Map<String, dynamic> profile) {
    request.jsonData = {...request.jsonData, ...profile};
    if (request is SessionRequest) request.sessionChanged();
  }

  /// Username user yang sedang login (dari respons login / me).
  static String username(CookieRequest request) {
    if (!request.loggedIn) return 'Guest';
    final value = request.jsonData['username'];
    return value is String && value.isNotEmpty ? value : 'Pengguna';
  }

  static String displayName(CookieRequest request) {
    final name = request.jsonData['nama_lengkap'];
    return name is String && name.trim().isNotEmpty
        ? name.trim()
        : username(request);
  }

  /// Kembali ke halaman asal dengan data yang dimuat memakai sesi baru.
  static void openLogin(BuildContext context,
      {RegistrationResult? registration}) {
    final navigator = Navigator.of(context);
    final origin = ModalRoute.of(context);
    navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => LoginPage(
          registration: registration,
          onAuthenticated: () {
            if (origin is MaterialPageRoute &&
                !origin.isFirst &&
                origin.isActive) {
              // Ganti saat login masih menutupi halaman asal agar data Guest
              // dan izin aksi dari respons lama ikut dimuat ulang.
              navigator.replace(
                oldRoute: origin,
                newRoute: MaterialPageRoute<void>(
                  builder: origin.builder,
                  settings: origin.settings,
                ),
              );
            }
            navigator.pop();
          },
        ),
      ),
    );
  }

  /// Logout ke Django, hapus sesi lokal, lalu kembali ke Beranda sebagai Guest.
  static Future<void> logout(BuildContext context) async {
    // Ambil semua yang butuh context SEBELUM await.
    final request = context.read<CookieRequest>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    if (kIsWeb) {
      await request.init();
      await request.local.setBool(_pendingBrowserLogoutKey, true);
    }
    final message =
        await _endServerSession(request, usesBrowserCookies: kIsWeb);
    await clearLocalSession(request);

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomePage()),
      (route) => false,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  static Future<String> _endServerSession(
    CookieRequest request, {
    required bool usesBrowserCookies,
  }) async {
    try {
      final response =
          await request.logout(ApiConfig.logoutUrl).timeout(_sessionTimeout);
      if (response is Map && response['status'] == true) {
        if (usesBrowserCookies) {
          await request.local.remove(_pendingBrowserLogoutKey);
        }
        return response['message']?.toString() ?? 'Logout berhasil!';
      }
    } catch (_) {
      // Sesi lokal tetap dibersihkan jika logout server gagal.
    }
    return 'Logout dari perangkat berhasil. Logout server belum terkonfirmasi.';
  }

  /// pbp_django_auth tidak menghapus cookie yang tersimpan di
  /// SharedPreferences saat logout, sehingga saat app dibuka lagi user
  /// dianggap masih login. Fungsi ini membersihkannya.
  static Future<void> clearLocalSession(CookieRequest request) async {
    await request.init();
    request.loggedIn = false;
    request.jsonData = {};
    request.cookies = {};
    request.headers.remove('cookie');
    await request.persist(jsonEncode({}));
    if (request is SessionRequest) request.sessionChanged();
  }
}
