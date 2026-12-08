import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../services/account_api.dart';
import '../widgets/account_ui.dart';

class PasswordResetPage extends StatefulWidget {
  const PasswordResetPage({super.key, this.initialUsername = ''});
  final String initialUsername;

  @override
  State<PasswordResetPage> createState() => _PasswordResetPageState();
}

class _PasswordResetPageState extends State<PasswordResetPage> {
  final _form = GlobalKey<FormState>();
  late final _username = TextEditingController(text: widget.initialUsername);
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _awaitingCode = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_username, _email, _code, _password, _confirm]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = AccountApi(context.read<CookieRequest>());
    final username = _username.text.trim();
    try {
      if (_awaitingCode) {
        await api.resetPassword({
          'username': username,
          'code': _code.text.trim(),
          'new_password1': _password.text,
          'new_password2': _confirm.text,
        });
        if (mounted) Navigator.of(context).pop(username);
      } else {
        await api.requestReset(username, _email.text.trim());
        if (mounted) setState(() => _awaitingCode = true);
      }
    } catch (error) {
      if (mounted) setState(() => _error = accountError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: AccountScaffold(
          title: _awaitingCode ? 'Buat kata sandi baru' : 'Lupa kata sandi?',
          subtitle: _awaitingCode
              ? 'Jika data akun cocok, kami mengirim kode ke emailmu.'
              : 'Masukkan username dan email akunmu.',
          busy: _busy,
          action: AccountButton(
              _awaitingCode ? 'Simpan kata sandi' : 'Lanjutkan',
              onPressed: _submit,
              busy: _busy),
          children: [
            if (_awaitingCode) ...[
              AccountField(
                  label: 'Kode dari email', controller: _code, enabled: !_busy),
              AccountField(
                  label: 'Kata sandi baru',
                  controller: _password,
                  password: true,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.newPassword]),
              AccountField(
                label: 'Konfirmasi kata sandi baru',
                controller: _confirm,
                password: true,
                enabled: !_busy,
                validator: (value) => value == _password.text
                    ? null
                    : 'Konfirmasi kata sandi tidak sama',
              ),
              AccountLink('Kembali ke pencarian akun',
                  onTap: _busy
                      ? null
                      : () => setState(() {
                            _code.clear();
                            _password.clear();
                            _confirm.clear();
                            _awaitingCode = false;
                            _error = null;
                          })),
            ] else ...[
              AccountField(
                  label: 'Username', controller: _username, enabled: !_busy),
              AccountField(
                  label: 'Email',
                  controller: _email,
                  email: true,
                  enabled: !_busy),
              AccountLink('Kembali ke halaman masuk',
                  onTap: _busy ? null : () => Navigator.of(context).pop()),
            ],
            if (_error case final error?)
              Text(error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
      );
}
