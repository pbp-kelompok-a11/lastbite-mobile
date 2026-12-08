import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../home/screens/home_page.dart';
import '../services/auth_service.dart';
import '../widgets/account_ui.dart';
import 'password_reset_page.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.onAuthenticated, this.registration});
  final VoidCallback? onAuthenticated;
  final RegistrationResult? registration;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  late final _username =
      TextEditingController(text: widget.registration?.username);
  final _password = TextEditingController();
  late AccountRole? _role = widget.registration?.role;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final request = context.read<CookieRequest>();
    try {
      final response = await AuthService.signIn(
          request, _username.text.trim(), _password.text);
      if (!mounted) return;
      if (!request.loggedIn) {
        setState(() => _error = response is Map
            ? response['message']?.toString() ?? 'Login gagal.'
            : 'Login gagal.');
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      final onAuthenticated = widget.onAuthenticated;
      if (onAuthenticated != null) {
        onAuthenticated();
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomePage()),
          (route) => false,
        );
      }
      messenger.showSnackBar(SnackBar(
          content: Text('Selamat datang, ${AuthService.username(request)}!')));
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Tidak bisa menghubungi server. Periksa koneksi lalu coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _register() async {
    final result = await Navigator.of(context).push<RegistrationResult>(
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );
    if (!mounted || result == null) return;
    setState(() {
      _role = result.role;
      _username.text = result.username;
      _password.clear();
      _error = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun berhasil dibuat. Silakan masuk.')));
  }

  Future<void> _reset() async {
    final resetUsername = await Navigator.of(context).push<String>(
      MaterialPageRoute(
          builder: (_) =>
              PasswordResetPage(initialUsername: _username.text.trim())),
    );
    if (!mounted || resetUsername == null) return;
    _username.text = resetUsername;
    _password.clear();
    setState(() => _error = null);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Kata sandi berhasil diperbarui. Silakan masuk.')));
  }

  @override
  Widget build(BuildContext context) => AutofillGroup(
        child: Form(
          key: _form,
          child: AccountScaffold(
            title: 'Selamat datang kembali',
            subtitle: _role == null
                ? 'Masuk untuk mulai menyelamatkan makanan.'
                : 'Masuk dengan akun ${_role!.label}.',
            busy: _busy,
            action: AccountButton('Masuk', onPressed: _submit, busy: _busy),
            children: [
              AccountField(
                  label: 'Username',
                  controller: _username,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.username]),
              AccountField(
                  label: 'Kata sandi',
                  controller: _password,
                  password: true,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.password]),
              if (_error case final error?)
                Text(error,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              AccountLink('Lupa kata sandi?', onTap: _busy ? null : _reset),
              const Divider(color: AccountStyle.line),
              AccountLink('Belum punya akun? Daftar',
                  onTap: _busy ? null : _register),
            ],
          ),
        ),
      );
}
