import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'auth/screens/auth_gate.dart';
import 'auth/services/session_request.dart';
import 'core/app_theme.dart';

void main() {
  runApp(const LastBiteApp());
}

class LastBiteApp extends StatelessWidget {
  const LastBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Satu CookieRequest dipakai bersama oleh semua halaman
    // (menyimpan cookie sesi Django setelah login).
    return InheritedProvider<CookieRequest>(
      create: (_) => SessionRequest(),
      startListening: (element, request) {
        final session = request as SessionRequest;
        final notify = element.markNeedsNotifyDependents;
        session.addListener(notify);
        return () => session.removeListener(notify);
      },
      dispose: (_, request) => (request as SessionRequest).dispose(),
      child: MaterialApp(
        title: 'LastBite',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const AuthGate(),
      ),
    );
  }
}
